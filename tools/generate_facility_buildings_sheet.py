#!/usr/bin/env python3
"""Generate Godot/art/buildings/facility_buildings_sheet.svg.

Nine 160x128 pixel-art facility frames on a 3x3 sheet (480x384). Every frame
shares one ground baseline (y=122) so the live renderer's collision, doors and
interaction anchors stay valid. Light comes from the upper left; every building
is drawn in a 3/4 top-down view with a readable roof plane and front facade.

Frames: 0 command center, 1 rival mining HQ, 2 semiconductor fab, 3 AI lab,
4 partner office, 5 ASIC machine market, 6 power utility, 7 bank, 8 land office.

The drawing code also marks what gives light (window panes, glass doors, signs,
neon bands, status lamps). Marks never change this art; they tell
tools/generate_facility_night_sheet.py where to paint the same buildings after
dark. Run that script too after editing a frame.

Run: python3 tools/generate_facility_buildings_sheet.py [--png preview.png]
"""
from __future__ import annotations

import random
import sys
from pathlib import Path

FW, FH = 160, 128
COLS, ROWS = 3, 3
GROUND = 122
OUT = Path(__file__).resolve().parents[1] / "Godot/art/buildings/facility_buildings_sheet.svg"

OUTLINE = "#141a20"


def hx(c: str) -> tuple[int, int, int]:
    c = c.lstrip("#")
    return int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16)


def shade(c: str, f: float) -> str:
    r, g, b = hx(c)
    if f >= 1.0:
        r, g, b = (int(r + (255 - r) * (f - 1.0)), int(g + (255 - g) * (f - 1.0)), int(b + (255 - b) * (f - 1.0)))
    else:
        r, g, b = int(r * f), int(g * f), int(b * f)
    return "#%02x%02x%02x" % (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)))


class Frame:
    def __init__(self, seed: int):
        self.px: list[list[str | None]] = [[None] * FW for _ in range(FH)]
        self.rng = random.Random(seed)
        # What gives light after dark: panes are [kind, x, y, w, h, colour] and
        # owner says which pane a pixel belongs to. Painting over a pixel
        # takes it away from its pane, so a door in front of a window stays dark.
        self.panes: list[list] = []
        self.owner: list[list[int | None]] = [[None] * FW for _ in range(FH)]
        self.beacons: list[tuple[int, int, str]] = []
        self.room = "office"  # what is behind this building's windows

    def set(self, x: int, y: int, c: str) -> None:
        if 0 <= x < FW and 0 <= y < FH:
            self.px[y][x] = c
            self.owner[y][x] = None

    def light(self, kind: str, x: int, y: int, w: int, h: int, c: str = "") -> None:
        """Mark a painted area as something that gives light after dark."""
        self.panes.append([kind, x, y, w, h, c])
        for yy in range(max(0, y), min(FH, y + h)):
            for xx in range(max(0, x), min(FW, x + w)):
                self.owner[yy][xx] = len(self.panes) - 1

    def beacon(self, x: int, y: int, c: str = "#ff4a3d") -> None:
        """A small warning or status lamp at this pixel."""
        self.beacons.append((x, y, c))

    def get(self, x: int, y: int):
        if 0 <= x < FW and 0 <= y < FH:
            return self.px[y][x]
        return None

    def rect(self, x: int, y: int, w: int, h: int, c: str) -> None:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.set(xx, yy, c)

    def hline(self, x: int, y: int, w: int, c: str) -> None:
        self.rect(x, y, w, 1, c)

    def vline(self, x: int, y: int, h: int, c: str) -> None:
        self.rect(x, y, 1, h, c)

    def box(self, x: int, y: int, w: int, h: int, c: str, outline: str = OUTLINE) -> None:
        self.rect(x, y, w, h, outline)
        self.rect(x + 1, y + 1, w - 2, h - 2, c)

    def noise(self, x: int, y: int, w: int, h: int, c: str, density: float) -> None:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                if self.rng.random() < density:
                    self.set(xx, yy, c)

    # ---- composite pieces -------------------------------------------------
    def roof(self, x: int, y: int, w: int, h: int, base: str, texture: str = "gravel") -> None:
        """Flat roof plane with a lit parapet on top/left and a shadowed lip."""
        self.box(x, y, w, h, base)
        self.hline(x + 1, y + 1, w - 2, shade(base, 1.35))
        self.vline(x + 1, y + 1, h - 2, shade(base, 1.2))
        self.hline(x + 1, y + h - 2, w - 2, shade(base, 0.78))
        self.vline(x + w - 2, y + 2, h - 3, shade(base, 0.85))
        if texture == "gravel":
            self.noise(x + 3, y + 3, w - 6, h - 6, shade(base, 0.9), 0.10)
            self.noise(x + 3, y + 3, w - 6, h - 6, shade(base, 1.12), 0.06)
        elif texture == "seam":
            for xx in range(x + 4, x + w - 3, 4):
                self.vline(xx, y + 3, h - 5, shade(base, 0.88))
                self.vline(xx + 1, y + 3, h - 5, shade(base, 1.08))
        elif texture == "panel":
            for yy in range(y + 5, y + h - 3, 6):
                self.hline(x + 3, yy, w - 6, shade(base, 0.9))

    def wall(self, x: int, y: int, w: int, h: int, base: str) -> None:
        self.box(x, y, w, h, base)
        self.hline(x + 1, y + 1, w - 2, shade(base, 0.62))  # roof overhang shadow
        self.hline(x + 1, y + 2, w - 2, shade(base, 0.80))
        self.vline(x + 1, y + 3, h - 4, shade(base, 1.12))
        self.hline(x + 1, y + h - 2, w - 2, shade(base, 0.72))  # base grime

    def window(self, x: int, y: int, w: int, h: int, glass: str, lit: bool = False) -> None:
        self.box(x, y, w, h, shade(glass, 1.25) if lit else glass)
        self.set(x + 1, y + 1, shade(glass, 1.7))
        if w > 4 and h > 3:
            self.set(x + 2, y + 1, shade(glass, 1.45))
            self.set(x + 1, y + 2, shade(glass, 1.45))
        self.hline(x + 1, y + h - 2, w - 2, shade(glass, 0.75))
        self.light(self.room, x + 1, y + 1, w - 2, h - 2)

    def glass_band(self, x: int, y: int, w: int, h: int, glass: str, mullion: int = 6, room: str = "") -> None:
        self.box(x, y, w, h, glass)
        for xx in range(x + mullion, x + w - 1, mullion):
            self.vline(xx, y + 1, h - 2, shade(glass, 0.55))
        for i in range(0, w - 2, 1):
            if (i % 9) < 2:
                yy = y + 1 + (i % 9)
                if yy < y + h - 1:
                    self.set(x + 1 + i, yy, shade(glass, 1.6))
        self.hline(x + 1, y + h - 2, w - 2, shade(glass, 0.7))
        for xx in range(x, x + w - 2, mullion):
            self.light(room or self.room, xx + 1, y + 1, min(mullion - 1, x + w - 2 - xx), h - 2)

    def door(self, x: int, y: int, w: int, h: int, c: str, glass: bool = False) -> None:
        self.box(x, y, w, h, c)
        if glass:
            self.rect(x + 2, y + 2, w - 4, h - 3, shade(c, 1.4))
            self.vline(x + w // 2, y + 2, h - 3, shade(c, 0.6))
            self.set(x + 2, y + 2, shade(c, 1.9))
            self.light("door", x + 2, y + 2, w - 4, h - 3)
        else:
            self.vline(x + w - 3, y + h // 2, 2, shade(c, 1.6))

    def rollup(self, x: int, y: int, w: int, h: int, c: str) -> None:
        self.box(x, y, w, h, c)
        for yy in range(y + 2, y + h - 1, 2):
            self.hline(x + 1, yy, w - 2, shade(c, 0.78))
        self.light("seam", x + 1, y + h - 2, w - 2, 1)

    def hvac(self, x: int, y: int, w: int = 12, h: int = 9) -> None:
        body = "#9aa3a8"
        self.box(x, y, w, h, body)
        self.hline(x + 1, y + 1, w - 2, shade(body, 1.25))
        self.rect(x + 1, y + h - 3, w - 2, 2, shade(body, 0.72))
        cx, cy = x + w // 2, y + h // 2 - 1
        for dx, dy in [(-2, 0), (2, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (1, -1), (-1, 1)]:
            self.set(cx + dx, cy + dy, "#3c4449")
        self.set(cx, cy, "#20262a")
        self.rect(x + 1, y + h, w - 1, 1, "#00000055")

    def vent(self, x: int, y: int, w: int = 6, h: int = 4) -> None:
        self.box(x, y, w, h, "#7d878c")
        self.hline(x + 1, y + 1, w - 2, "#b3bcc0")

    def antenna(self, x: int, y_top: int, y_base: int, light: str = "#ff5a4f") -> None:
        self.vline(x, y_top, y_base - y_top, "#3a4248")
        self.vline(x + 1, y_top + 1, y_base - y_top - 1, "#8a949a")
        for yy in range(y_top + 4, y_base - 1, 4):
            self.hline(x - 1, yy, 4, "#5b656b")
        self.set(x, y_top - 1, light)
        self.set(x + 1, y_top - 1, shade(light, 1.4))
        self.beacon(x, y_top - 1, light)

    def dish(self, x: int, y: int) -> None:
        self.rect(x + 1, y, 6, 1, OUTLINE)
        self.rect(x, y + 1, 8, 3, OUTLINE)
        self.rect(x + 1, y + 1, 6, 2, "#d8dde0")
        self.hline(x + 2, y + 1, 3, "#ffffff")
        self.rect(x + 3, y + 4, 2, 3, "#4a5257")

    def sign(self, x: int, y: int, w: int, h: int, c: str, text_c: str = "#ffffff") -> None:
        self.box(x, y, w, h, c)
        self.hline(x + 1, y + 1, w - 2, shade(c, 1.3))
        # abstract lettering: dashed light pixels on the mid row
        for xx in range(x + 3, x + w - 3):
            if (xx - x) % 4 != 0:
                self.set(xx, y + h // 2, text_c)
        self.light("sign", x + 1, y + 1, w - 2, h - 2, text_c)

    def steps(self, x: int, y: int, w: int) -> None:
        self.rect(x, y, w, 2, "#8f948f")
        self.hline(x, y, w, "#b6bab4")
        self.rect(x - 1, y + 2, w + 2, 2, "#7d827d")
        self.hline(x - 1, y + 2, w + 2, "#a3a7a1")

    def shrub(self, x: int, y: int, w: int = 8) -> None:
        h = 5
        self.rect(x + 1, y, w - 2, 1, OUTLINE)
        self.rect(x, y + 1, w, h - 1, OUTLINE)
        self.rect(x + 1, y + 1, w - 2, h - 2, "#3f7a3a")
        self.hline(x + 2, y + 1, w - 4, "#62a04f")
        self.set(x + 2, y + 2, "#7cb85a")
        self.hline(x + 1, y + h - 2, w - 2, "#2c5a2c")

    def foundation(self, x: int, w: int, c: str = "#6e746f") -> None:
        self.rect(x, GROUND - 3, w, 3, OUTLINE)
        self.rect(x + 1, GROUND - 3, w - 2, 2, c)
        self.hline(x + 1, GROUND - 3, w - 2, shade(c, 1.25))


# ---------------------------------------------------------------------------
# Frames
# ---------------------------------------------------------------------------

def command_center(f: Frame) -> None:
    accent = "#3fd37b"
    # main block
    f.roof(18, 34, 124, 34, "#5d6870")
    f.wall(18, 67, 124, 52, "#c9d1d4")
    f.foundation(16, 128)
    # tower with ops floor
    f.roof(54, 18, 52, 20, "#4b565d")
    f.wall(54, 37, 52, 14, "#aeb8bc")
    f.glass_band(57, 40, 46, 8, "#2b6f8f", 5)
    f.rect(54, 50, 52, 2, accent)
    f.light("neon", 54, 50, 52, 2, accent)
    # rooftop kit
    f.hvac(24, 40)
    f.hvac(38, 40)
    f.hvac(112, 41)
    f.vent(126, 52)
    f.vent(26, 54, 8, 4)
    f.dish(116, 22)
    f.antenna(64, 6, 20, "#ff5a4f")
    f.antenna(94, 10, 20, accent)
    # facade glass
    f.glass_band(24, 74, 50, 14, "#2f7da0", 6)
    f.glass_band(86, 74, 50, 14, "#2f7da0", 6)
    f.glass_band(24, 92, 42, 14, "#2a6f8f", 6, "racks")
    f.glass_band(94, 92, 42, 14, "#2a6f8f", 6, "racks")
    # accent band + entrance canopy
    f.rect(19, 70, 122, 2, accent)
    f.light("neon", 19, 70, 122, 2, accent)
    f.box(64, 88, 32, 5, "#2d363c")
    f.hline(65, 89, 30, accent)
    f.light("neon", 65, 89, 30, 1, accent)
    f.door(70, 96, 20, 23, "#2c5164", glass=True)
    f.steps(68, 117, 24)
    f.shrub(26, 112, 10)
    f.shrub(124, 112, 10)
    f.sign(100, 108, 18, 7, "#1f2b31", accent)


def rival_hq(f: Frame) -> None:
    accent = "#e2574c"
    # corrugated mining warehouse with stacks
    f.roof(16, 36, 128, 38, "#7f8a90", "seam")
    f.wall(16, 73, 128, 46, "#5b646a")
    f.foundation(14, 132)
    # ridge vents & exhaust fans
    for x in (30, 58, 86, 114):
        f.box(x, 44, 14, 10, "#454e54")
        f.rect(x + 2, 46, 10, 6, "#2a3136")
        f.light("vent", x + 2, 46, 10, 6)
        for dx in range(3, 12, 3):
            f.vline(x + dx, 46, 6, "#6b767c")
    f.hvac(30, 58, 12, 8)
    f.hvac(118, 58, 12, 8)
    # exhaust stacks
    for x in (24, 128):
        f.box(x, 12, 8, 30, "#8b9499")
        f.vline(x + 1, 13, 28, "#c2c9cc")
        f.rect(x + 1, 14, 6, 3, accent)
        f.rect(x + 1, 22, 6, 2, shade(accent, 0.7))
        f.beacon(x + 3, 12)
    # facade: siding + high windows + loading doors
    for x in range(18, 142, 3):
        f.vline(x, 76, 40, "#535c62")
    f.rect(17, 76, 126, 3, accent)
    f.room = "racks"
    for x in (22, 40, 104, 122):
        f.window(x, 82, 14, 7, "#3a6b80")
    f.rollup(24, 96, 24, 23, "#8d969b")
    f.rollup(112, 96, 24, 23, "#8d969b")
    f.door(68, 98, 24, 21, "#384147", glass=True)
    f.sign(62, 84, 36, 8, "#20272c", accent)
    f.steps(66, 117, 28)
    # hazard bollards
    for x in (54, 100):
        f.rect(x, 108, 3, 11, "#f0c040")
        f.hline(x, 111, 3, OUTLINE)
        f.hline(x, 115, 3, OUTLINE)


def semiconductor_fab(f: Frame) -> None:
    accent = "#4db3e6"
    f.roof(8, 38, 144, 36, "#d7dcdf", "panel")
    f.wall(8, 73, 144, 46, "#e9edef")
    f.foundation(6, 148)
    # roof ducting and scrubbers
    f.rect(20, 50, 120, 4, OUTLINE)
    f.rect(21, 51, 118, 2, "#a9b3b8")
    f.hline(21, 51, 118, "#d3dade")
    for x in (24, 52, 80, 108):
        f.box(x, 42, 10, 12, "#b8c1c6")
        f.hline(x + 1, 43, 8, "#e5eaec")
    for x in (40, 96, 124):
        f.box(x, 24, 10, 22, "#c3cbcf")
        f.vline(x + 1, 25, 20, "#eef2f3")
        f.rect(x + 1, 26, 8, 2, accent)
        f.beacon(x + 4, 24)
    f.hvac(132, 58, 14, 9)
    # facade: clean-room panel grid, a narrow blue window strip
    for x in range(9, 151, 12):
        f.vline(x, 76, 41, "#cfd5d8")
    f.glass_band(14, 80, 132, 6, "#3a7fa6", 11, "cleanroom")
    f.rect(9, 90, 142, 2, accent)
    f.light("neon", 9, 90, 142, 2, accent)
    f.door(72, 96, 16, 23, "#5d6a72", glass=True)
    f.rollup(112, 98, 26, 21, "#a8b1b6")
    f.sign(18, 98, 34, 8, "#25303a", accent)
    f.steps(70, 117, 20)
    f.shrub(54, 113, 10)


def ai_lab(f: Frame) -> None:
    accent = "#9f6bff"
    f.roof(22, 30, 116, 36, "#3c4148")
    f.wall(22, 65, 116, 54, "#2b3038")
    f.foundation(20, 120)
    # glass curtain wall
    f.glass_band(26, 70, 108, 46, "#355a86", 9)
    for y in (84, 100):
        f.hline(27, y, 106, "#1d2a3a")
    # lit server floors
    for x in range(30, 130, 9):
        f.set(x, 76, "#9fd2ff")
        f.set(x + 3, 92, "#b89cff")
        f.set(x + 5, 108, "#9fd2ff")
    # one glass bay per rack aisle on each of the three floors
    f.panes.clear()
    for y, h in ((71, 13), (85, 15), (101, 14)):
        for x in range(26, 133, 9):
            f.light("servers", x + 1, y, min(8, 132 - x), h)
    # roof cooling towers
    for x in (30, 58, 86):
        f.box(x, 36, 22, 18, "#59626b")
        f.rect(x + 3, 38, 16, 14, "#2d3339")
        for k in range(4):
            f.hline(x + 4, 39 + k * 3, 14, "#6b757e")
        f.rect(x + 8, 42, 6, 6, "#1a1f24")
    f.box(114, 36, 18, 18, "#515a62")
    f.dish(118, 40)
    f.rect(23, 66, 114, 2, accent)
    f.light("neon", 23, 66, 114, 2, accent)
    f.box(66, 100, 28, 19, "#1d2430")
    f.door(70, 102, 20, 17, "#3c4f73", glass=True)
    f.rect(66, 100, 28, 2, accent)
    f.light("neon", 66, 100, 28, 2, accent)
    f.steps(68, 117, 24)
    f.shrub(28, 112, 9)
    f.shrub(122, 112, 9)


def partner_office(f: Frame) -> None:
    accent = "#36b3a0"
    brick = "#9c5a45"
    f.roof(24, 28, 112, 34, "#5f5650", "gravel")
    f.wall(24, 61, 112, 58, brick)
    f.foundation(22, 116, "#7a746e")
    # brick coursing
    for y in range(66, 116, 3):
        off = 0 if (y // 3) % 2 else 3
        for x in range(26 + off, 134, 6):
            f.set(x, y, shade(brick, 0.82))
    f.hline(25, 88, 110, shade(brick, 1.25))
    for row, y in enumerate((68, 92)):
        for x in range(32, 132, 18):
            if row == 1 and 66 <= x <= 88:
                continue
            f.window(x, y, 12, 13, "#3f6f84")
            f.hline(x - 1, y + 13, 14, "#d9d2c3")
    f.hvac(36, 36)
    f.hvac(108, 36)
    f.vent(60, 40, 8, 5)
    # awning entrance
    f.rect(62, 92, 36, 6, OUTLINE)
    for x in range(63, 97):
        f.vline(x, 93, 4, accent if (x // 4) % 2 else "#f2efe6")
    f.door(70, 99, 20, 20, "#3e4a50", glass=True)
    f.steps(68, 117, 24)
    f.shrub(28, 112, 12)
    f.shrub(120, 112, 12)


def machine_market(f: Frame) -> None:
    accent = "#f08a2c"
    f.roof(10, 40, 140, 30, "#8c959a", "seam")
    f.wall(10, 69, 140, 50, "#c8c2b4")
    f.foundation(8, 144)
    f.hvac(20, 46)
    f.hvac(128, 46)
    f.vent(70, 50, 20, 6)
    # big storefront sign band
    f.rect(11, 72, 138, 10, OUTLINE)
    f.rect(12, 73, 136, 8, accent)
    f.hline(12, 73, 136, shade(accent, 1.35))
    for x in range(40, 120):
        if (x // 3) % 3 != 0:
            f.set(x, 77, "#2b2118")
    f.light("lightbox", 12, 73, 136, 8, accent)
    # ASIC rack glimpses in show windows
    for x0 in (16, 110):
        f.glass_band(x0, 86, 34, 22, "#3a6f86", 34, "shop")
        for k in range(3):
            f.box(x0 + 3 + k * 10, 92, 8, 14, "#3a4248")
            for yy in range(94, 104, 3):
                f.hline(x0 + 4 + k * 10, yy, 6, "#6ee39b")
                f.light("leds", x0 + 4 + k * 10, yy, 6, 1, "#6ee39b")
    f.rollup(56, 88, 22, 31, "#9aa2a6")
    f.door(84, 94, 20, 25, "#3a4e5a", glass=True)
    f.steps(82, 117, 24)
    # pallet stack
    f.box(138, 106, 10, 13, "#a07a4a")
    f.hline(139, 110, 8, "#6e5233")
    f.hline(139, 114, 8, "#6e5233")


def power_utility(f: Frame) -> None:
    accent = "#f2c230"
    f.roof(12, 40, 84, 30, "#6b747a")
    f.wall(12, 69, 84, 50, "#b9b29c")
    f.foundation(10, 88)
    f.hvac(20, 46)
    f.vent(60, 50, 10, 5)
    f.antenna(84, 20, 44, "#ff5a4f")
    for x in (20, 42, 64):
        f.window(x, 76, 16, 10, "#3f6f84")
    f.rect(13, 90, 82, 3, accent)
    f.light("neon", 13, 91, 82, 1, accent)
    f.door(40, 98, 18, 21, "#3e4a50", glass=True)
    f.sign(64, 98, 26, 9, "#2a2f33", accent)
    # lightning glyph
    for (dx, dy) in [(0, 0), (1, 0), (-1, 1), (0, 1), (-2, 2), (-1, 2), (0, 2), (1, 2), (0, 3), (-1, 4)]:
        f.set(76 + dx, 100 + dy, OUTLINE)
    f.steps(38, 117, 22)
    # fenced transformer yard: gravel pad, back fence, transformers, low front rail
    f.rect(98, 80, 56, 39, OUTLINE)
    f.rect(99, 81, 54, 37, "#8a8c86")
    f.noise(99, 81, 54, 37, "#757770", 0.18)
    f.noise(99, 81, 54, 37, "#a3a59e", 0.10)
    for x in range(99, 153, 5):
        f.vline(x, 72, 10, "#6d757a")
    f.hline(99, 73, 54, "#9aa2a6")
    f.hline(99, 77, 54, "#9aa2a6")
    for x in (104, 128):
        f.box(x, 86, 20, 24, "#6e7a72")
        f.hline(x + 1, 87, 18, "#a5b6aa")
        f.vline(x + 1, 88, 21, "#879a8d")
        for k in range(3):
            f.vline(x + 5 + k * 5, 90, 17, "#55615a")
        for k in range(3):
            f.box(x + 4 + k * 5, 79, 3, 8, "#e6e0d2")
            f.set(x + 5 + k * 5, 79, "#8a5a3a")
        f.beacon(x + 16, 88, "#5dff9b")
        f.rect(x + 1, 110, 19, 1, "#00000055")
    for x in range(99, 153, 6):
        f.vline(x, 111, 8, "#6d757a")
    f.hline(99, 112, 54, "#b3babe")
    f.hline(99, 116, 54, "#b3babe")


def bank(f: Frame) -> None:
    accent = "#d8b24a"
    stone = "#e3dccb"
    f.roof(20, 34, 120, 26, "#7a7468", "panel")
    # pediment
    for i in range(14):
        f.hline(46 + i * 2, 50 - i, 68 - i * 4, OUTLINE)
        f.hline(47 + i * 2, 51 - i, 66 - i * 4, shade(stone, 1.05 if i < 12 else 1.0))
        f.light("pediment", 47 + i * 2, 51 - i, 66 - i * 4, 1)
    f.rect(46, 51, 68, 2, OUTLINE)
    f.set(80, 41, accent)
    f.hline(79, 43, 3, accent)
    f.wall(20, 59, 120, 60, stone)
    f.foundation(16, 128, "#a9a394")
    f.rect(21, 60, 118, 4, shade(stone, 0.85))
    f.hline(21, 63, 118, accent)
    # columns
    for x in range(30, 132, 16):
        f.rect(x - 1, 66, 9, 3, OUTLINE)
        f.rect(x, 67, 7, 1, "#f4efe4")
        f.rect(x, 69, 7, 44, OUTLINE)
        f.rect(x + 1, 69, 5, 44, "#f1ebde")
        f.vline(x + 1, 69, 44, "#ffffff")
        f.vline(x + 5, 69, 44, shade(stone, 0.80))
        f.light("uplight", x + 1, 69, 5, 44)
        f.rect(x - 1, 112, 9, 3, OUTLINE)
        f.rect(x, 113, 7, 1, "#cfc8b8")
    # shadowed portico windows behind columns
    for x in range(38, 130, 16):
        f.rect(x, 74, 7, 30, "#4d4a43")
        f.rect(x + 1, 76, 5, 12, "#3e5f70")
        f.set(x + 1, 76, "#9ed0e6")
        f.light("bank", x + 1, 76, 5, 12)
    f.door(72, 92, 16, 21, "#5a3d22")
    f.hline(73, 92, 14, accent)
    f.light("porch", 73, 93, 14, 19)
    f.steps(56, 115, 48)
    f.rect(52, 119, 56, 3, "#8d8a80")


def land_office(f: Frame) -> None:
    accent = "#7fbf4d"
    wood = "#b98d5c"
    # pitched shingle roof
    for i in range(28):
        y = 30 + i
        f.hline(30 - i // 3, y, 100 + (i // 3) * 2, OUTLINE)
        c = "#7b4a3a" if (i // 3) % 2 else "#8e5a46"
        f.hline(31 - i // 3, y, 98 + (i // 3) * 2, c)
    for x in range(26, 134, 6):
        for y in range(33, 58, 6):
            f.set(x + (y // 6) % 2 * 3, y, "#5e382c")
    f.hline(31, 30, 98, "#b57a62")
    f.rect(22, 57, 116, 2, OUTLINE)
    f.box(104, 18, 10, 18, "#8f6f62")
    f.hline(105, 19, 8, "#b49386")
    f.rect(105, 16, 8, 2, "#c7c7c7")
    # clapboard wall
    f.wall(26, 59, 108, 60, wood)
    for y in range(63, 116, 3):
        f.hline(27, y, 106, shade(wood, 0.80))
    f.room = "home"
    f.window(36, 70, 16, 14, "#4a7a88")
    f.window(108, 70, 16, 14, "#4a7a88")
    f.window(36, 92, 16, 14, "#4a7a88")
    f.window(108, 92, 16, 14, "#4a7a88")
    for x in (34, 52, 106, 124):
        f.rect(x, 70, 2, 14, "#3d6b4a")
    # porch
    f.rect(60, 84, 40, 4, OUTLINE)
    f.rect(61, 85, 38, 2, "#6b4a32")
    for x in (61, 97):
        f.rect(x, 88, 2, 30, "#e8dcc4")
    f.door(72, 94, 16, 25, "#5d3f2a")
    f.set(85, 106, accent)
    f.beacon(80, 89, "#ffdf9a")
    f.light("porch", 73, 95, 14, 23)
    f.rect(60, 116, 40, 3, "#7a5a3c")
    f.hline(60, 116, 40, "#a07a52")
    f.sign(64, 74, 32, 8, "#2f4a2a", accent)
    # survey stake + flag
    f.vline(146, 92, 27, "#5a4030")
    f.rect(147, 92, 6, 4, "#f05a3c")
    f.shrub(16, 112, 10)


def rival_hash_farm(f: Frame) -> None:
    """Rival variant: long, low hash farm with a sawtooth roof and fan wall."""
    accent = "#e2574c"
    # sawtooth roof bays
    f.rect(10, 40, 140, 34, OUTLINE)
    for i, x in enumerate(range(11, 149, 23)):
        w = min(23, 149 - x)
        for yy in range(41, 73):
            t = (yy - 41) / 32.0
            c = "#9aa4a9" if t < 0.35 else ("#7f8a90" if t < 0.8 else "#5f6a70")
            f.hline(x, yy, w, c)
        f.rect(x, 41, w, 6, "#3b6f8a")
        f.hline(x, 41, w, "#7fb3cc")
        f.vline(x + w - 1, 41, 32, OUTLINE)
        f.light("skylight", x, 41, w - 1, 6)
    f.hline(11, 73, 138, OUTLINE)
    f.wall(10, 73, 140, 46, "#6a7378")
    f.foundation(8, 144)
    # fan wall: exhaust fans across the facade
    for x in range(16, 140, 18):
        f.box(x, 80, 14, 14, "#3a4248")
        f.rect(x + 2, 82, 10, 10, "#20262a")
        f.light("fan", x + 2, 82, 10, 10)
        for dx, dy in [(-3, 0), (3, 0), (0, -3), (0, 3), (-2, -2), (2, 2), (2, -2), (-2, 2), (0, 0)]:
            f.set(x + 7 + dx, 87 + dy, "#7d888e")
    f.rect(11, 76, 138, 3, accent)
    f.door(70, 98, 20, 21, "#384147", glass=True)
    f.rollup(20, 100, 26, 19, "#8d969b")
    f.rollup(114, 100, 26, 19, "#8d969b")
    f.sign(52, 104, 14, 7, "#20272c", accent)
    f.steps(68, 117, 24)
    # cooling pipes along the roof edge
    f.rect(14, 36, 132, 3, OUTLINE)
    f.hline(15, 37, 130, "#b9c2c6")


def rival_immersion_hall(f: Frame) -> None:
    """Rival variant: concrete immersion-cooling hall with dry coolers and tanks."""
    accent = "#e2574c"
    f.roof(30, 36, 112, 34, "#8e918c")
    f.wall(30, 69, 112, 50, "#b7b4aa")
    f.foundation(28, 116, "#7a776f")
    # tilt-up panel seams
    for x in range(31, 141, 14):
        f.vline(x, 72, 45, "#a19e94")
    # dry coolers on the roof
    for x in (38, 66, 94):
        f.box(x, 42, 24, 14, "#6f7a80")
        for k in range(3):
            cx = x + 4 + k * 7
            f.rect(cx, 45, 5, 5, "#252c31")
            f.set(cx + 2, 47, "#8f9aa0")
        f.hline(x + 1, 43, 22, "#9fa9ae")
    f.vent(124, 46, 10, 6)
    # coolant tanks on the left
    for x in (10, 21):
        f.box(x, 58, 10, 61, "#cfd5d8")
        f.vline(x + 1, 59, 59, "#f1f4f5")
        f.vline(x + 7, 59, 59, "#a9b2b6")
        f.rect(x + 1, 66, 8, 2, accent)
        f.rect(x + 2, 55, 6, 3, OUTLINE)
    f.rect(20, 84, 10, 2, "#59636a")
    f.beacon(14, 55)
    f.beacon(25, 55)
    f.rect(31, 76, 110, 3, accent)
    f.room = "tanks"
    for x in (38, 56, 104, 122):
        f.window(x, 84, 12, 8, "#3a6b80")
    f.door(74, 96, 24, 23, "#3f4a50", glass=True)
    f.sign(102, 100, 30, 8, "#20272c", accent)
    f.steps(76, 117, 20)
    f.shrub(40, 112, 10)


RIVAL_VARIANTS = [rival_hash_farm, rival_immersion_hall]
VARIANT_OUT = Path(__file__).resolve().parents[1] / "Godot/art/buildings/rival_hq_variants.svg"


FRAMES = [command_center, rival_hq, semiconductor_fab, ai_lab, partner_office,
          machine_market, power_utility, bank, land_office]


def add_drop_outline(f: Frame) -> None:
    """Ensure every filled silhouette pixel touching transparency is outlined."""
    edge = []
    for y in range(FH):
        for x in range(FW):
            if f.px[y][x] is not None:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                c = f.get(x + dx, y + dy)
                if c is not None and c != OUTLINE and not c.endswith("55"):
                    edge.append((x, y))
                    break
    for x, y in edge:
        if y < GROUND:
            f.px[y][x] = OUTLINE


def render(fns=None) -> list[Frame]:
    frames = []
    for i, fn in enumerate(fns or FRAMES):
        f = Frame(1000 + i)
        fn(f)
        add_drop_outline(f)
        frames.append(f)
    return frames


def to_svg(frames: list[Frame], cols: int = COLS, rows: int = ROWS) -> str:
    out = ['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d" shape-rendering="crispEdges">'
           % (FW * cols, FH * rows, FW * cols, FH * rows),
           "<!-- Generated by tools/generate_facility_buildings_sheet.py. Edit the generator, not this file. -->"]
    for i, f in enumerate(frames):
        ox, oy = (i % cols) * FW, (i // cols) * FH
        out.append('<g id="frame%d">' % i)
        for y in range(FH):
            x = 0
            while x < FW:
                c = f.px[y][x]
                if c is None:
                    x += 1
                    continue
                run = 1
                while x + run < FW and f.px[y][x + run] == c:
                    run += 1
                if len(c) == 9:
                    out.append('<rect x="%d" y="%d" width="%d" height="1" fill="%s" fill-opacity="%.2f"/>'
                               % (ox + x, oy + y, run, c[:7], int(c[7:], 16) / 255.0))
                else:
                    out.append('<rect x="%d" y="%d" width="%d" height="1" fill="%s"/>' % (ox + x, oy + y, run, c))
                x += run
        out.append("</g>")
    out.append("</svg>")
    return "\n".join(out) + "\n"


def to_png(frames: list[Frame], path: str, scale: int = 3) -> None:
    from PIL import Image
    cols = min(COLS, len(frames))
    rows = (len(frames) + cols - 1) // cols
    img = Image.new("RGBA", (FW * cols, FH * rows), (90, 150, 80, 255))
    for i, f in enumerate(frames):
        ox, oy = (i % cols) * FW, (i // cols) * FH
        for y in range(FH):
            for x in range(FW):
                c = f.px[y][x]
                if c is not None:
                    r, g, b = hx(c[:7])
                    if len(c) == 9:
                        a = int(c[7:], 16) / 255.0
                        br, bg, bb, _ = img.getpixel((ox + x, oy + y))
                        r, g, b = int(br * (1 - a) + r * a), int(bg * (1 - a) + g * a), int(bb * (1 - a) + b * a)
                    img.putpixel((ox + x, oy + y), (r, g, b, 255))
    img = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
    img.save(path)


if __name__ == "__main__":
    frames = render()
    OUT.write_text(to_svg(frames))
    variants = render(RIVAL_VARIANTS)
    VARIANT_OUT.write_text(to_svg(variants, len(variants), 1))
    if "--png" in sys.argv:
        target = sys.argv[sys.argv.index("--png") + 1]
        to_png(frames, target)
        to_png(variants, target.replace(".png", "-rivals.png"))
    print("wrote", OUT)
