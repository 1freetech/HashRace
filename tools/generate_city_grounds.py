#!/usr/bin/env python3
"""Paint the grounds of every building in HQ City.

Each building stands in a plot the player cannot walk on (WorldScale's
collision rectangle, rounded out to whole 48 px tiles). This paints what is on
that land: forecourts, hedges, flower beds, parked cars, yards with machines,
each building its own. Lawn stays transparent, so the live grass shows
through. Everything is flat under the building: nothing here changes where
anyone can walk.

Writes
  Godot/art/terrain/city_grounds.png        the plots by day
  Godot/art/terrain/city_grounds_night.png  their lamps after dark
  Godot/scripts/city_grounds_data.gd        where each plot is on the sheet

Run: python3 tools/generate_city_grounds.py [--preview DIR]
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "Godot/art/terrain"
DATA_OUT = ROOT / "Godot/scripts/city_grounds_data.gd"

# One art pixel is 2 x 2 in the world, like the trees.
SCALE = 2
# World rectangle of a plot round its building's position, by plot size, and
# the building's ground line and half width (all in world pixels).
SIZES = {
    "big": ((-192, -192, 384, 336), 82, 118),
    "partner": ((-144, -144, 288, 240), 67, 98),
    "service": ((-192, -144, 384, 240), 70, 106),
}
OUTLINE = "#151a22"
LEAF_LINE = "#204a28"
LEAF = ["#2c5a2c", "#427a37", "#5f9c45", "#8cc45e"]
SHADE = "#0d1a12"

RGB = tuple[int, int, int]


def hx(c: str) -> RGB:
    return int(c[1:3], 16), int(c[3:5], 16), int(c[5:7], 16)


def mix(a: str, b: str, t: float) -> str:
    x, y = hx(a), hx(b)
    return "#%02x%02x%02x" % tuple(int(round(p + (q - p) * t)) for p, q in zip(x, y))


def light(c: str, t: float) -> str:
    return mix(c, "#fff6e0", t)


def dark(c: str, t: float) -> str:
    return mix(c, "#0d1220", t)


class Plot:
    """A see-through picture of one piece of land."""

    def __init__(self, size: str, seed: int):
        (x, y, w, h), ground, half = SIZES[size]
        self.w, self.h = w // SCALE, h // SCALE
        self.px: list[list[tuple[float, float, float, float]]] = [[(0.0, 0.0, 0.0, 0.0)] * self.w for _ in range(self.h)]
        self.lamps: dict[tuple[int, int], tuple[RGB, float]] = {}
        self.rng = random.Random(seed)
        # The building, in this picture's pixels.
        self.base = (ground - y) // SCALE
        self.left = (-half - x) // SCALE
        self.right = (half - x) // SCALE
        self.mid = -x // SCALE

    def put(self, x: float, y: float, c: str, a: float = 1.0) -> None:
        x, y = int(x), int(y)
        if not (0 <= x < self.w and 0 <= y < self.h):
            return
        r, g, b = hx(c)
        R, G, B, A = self.px[y][x]
        out = a + A * (1 - a)
        if out <= 0:
            return
        k = A * (1 - a)
        self.px[y][x] = ((r * a + R * k) / out, (g * a + G * k) / out, (b * a + B * k) / out, out)

    def rect(self, x: float, y: float, w: float, h: float, c: str, a: float = 1.0) -> None:
        for yy in range(int(y), int(y) + int(h)):
            for xx in range(int(x), int(x) + int(w)):
                self.put(xx, yy, c, a)

    def box(self, x: int, y: int, w: int, h: int, fill: str, edge: str = OUTLINE) -> None:
        self.rect(x, y, w, h, edge)
        self.rect(x + 1, y + 1, w - 2, h - 2, fill)

    def oval(self, cx: float, cy: float, rx: float, ry: float, c: str, a: float = 1.0) -> None:
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                    self.put(x, y, c, a)

    def lamp(self, x: float, y: float, r: float, c: str = "#ffc978", strength: float = 0.5) -> None:
        """Light on the ground after dark, in soft steps."""
        for yy in range(int(y - r * 0.7), int(y + r * 0.7) + 1):
            for xx in range(int(x - r), int(x + r) + 1):
                d = math.hypot((xx - x) / r, (yy - y) / (r * 0.7))
                if d < 1.0 and 0 <= xx < self.w and 0 <= yy < self.h:
                    a = strength * (1.0 - d) ** 1.4
                    old = self.lamps.get((xx, yy))
                    if old is None or old[1] < a:
                        self.lamps[(xx, yy)] = (hx(c), a)

    def spark(self, x: int, y: int, c: str) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.lamps[(x, y)] = (hx(c), 1.0)


# --- Ground ---------------------------------------------------------------------

PAVING = {"stone": ("#c3bda9", 6, 4), "slab": ("#aaa99c", 10, 6)}


def pave(p: Plot, x: int, y: int, w: int, h: int, kind: str = "slab") -> None:
    c, gx, gy = PAVING[kind]
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            row = (yy - y) // gy
            shift = gx // 2 if kind == "stone" and row % 2 else 0
            seam = (yy - y) % gy == 0 or (xx - x + shift) % gx == 0
            tone = ((xx - x + shift) // gx * 7 + row * 13) % 5
            p.put(xx, yy, dark(c, 0.20) if seam else (light(c, 0.07) if tone == 1 else (dark(c, 0.06) if tone == 3 else c)))
    for xx in range(x, x + w):
        p.put(xx, y, light(c, 0.25))
        p.put(xx, y + h - 1, dark(c, 0.34))
    for yy in range(y, y + h):
        p.put(x, yy, light(c, 0.18))
        p.put(x + w - 1, yy, dark(c, 0.34))


def turf(p: Plot, x: int, y: int, w: int, h: int) -> None:
    """Grass pavers: a stone grid with grass in its holes, firm enough for
    cars and machines. Most ground people work on is this, so the town stays
    green."""
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            rim = xx in (x, x + w - 1) or yy in (y, y + h - 1)
            if rim:
                c = "#90ab83" if (xx + yy - x - y) % 4 else "#76936b"
            elif (xx - x) % 4 == 0 or (yy - y) % 4 == 0:
                c = "#82a076" if p.rng.random() < 0.88 else "#71905f"
            else:
                c = "#548547" if p.rng.random() < 0.80 else ("#659a53" if p.rng.random() < 0.6 else "#48773e")
            p.put(xx, yy, c)


def mown(p: Plot, x: int, y: int, w: int, h: int, band: int = 5) -> None:
    """A lawn somebody looks after: stripes laid over the live grass."""
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            even = ((xx - x) // band) % 2 == 0
            p.put(xx, yy, "#a9d46a" if even else "#1f4a24", 0.13 if even else 0.10)


def shadow(p: Plot, x: float, y: float, w: float, h: float, a: float = 0.28) -> None:
    p.rect(x, y, w, h, SHADE, a)


def pad(p: Plot, x: int, y: int, w: int) -> None:
    """The edge of the slab a machine stands on; y is the machine's foot."""
    shadow(p, x + 1, y + 1, w, 1, 0.24)
    p.rect(x, y - 1, w, 2, "#9a9d94")


# --- Plants ---------------------------------------------------------------------

def hedge(p: Plot, x: int, y: int, w: int, h: int = 7) -> None:
    """A clipped hedge, lit along its rounded top: y is its foot, h its height."""
    top = y - h
    shadow(p, x + 1, y, w + 1, 2)
    shadow(p, x + w, top + 3, 2, h - 2)
    for xx in range(x, x + w):
        # Bushes planted six pixels apart, grown into each other.
        dip = 1 if (xx - x) % 6 == 5 or xx in (x, x + w - 1) else 0
        p.rect(xx, top + dip, 1, h - dip, LEAF_LINE)
        if xx in (x, x + w - 1):
            continue
        for yy in range(top + dip + 1, y - 1):
            r = p.rng.random()
            deep = yy - top - dip - 1
            n = 3 if deep == 0 and (xx - x) % 6 < 3 else (2 if deep < (h - 2) * 0.55 else 1)
            n += (1 if r > 0.90 else (-1 if r < 0.14 else 0)) - (1 if (xx - x) % 6 == 5 else 0)
            p.put(xx, yy, LEAF[max(0, min(3, n))])


def hedge_down(p: Plot, x: int, y: int, h: int, w: int = 6) -> None:
    """A hedge that runs away from you: seen from above, with a front end."""
    shadow(p, x + w, y + 2, 2, h)
    for yy in range(y, y + h):
        dip = 1 if (yy - y) % 6 == 5 else 0
        p.rect(x + dip, yy, w - dip, 1, LEAF_LINE)
        if yy in (y, y + h - 1):
            continue
        for xx in range(x + dip + 1, x + w - 1):
            r = p.rng.random()
            n = 3 if xx == x + dip + 1 and (yy - y) % 6 < 3 else (2 if xx < x + w - 2 else 1)
            n += (1 if r > 0.90 else (-1 if r < 0.14 else 0)) - (1 if dip or yy > y + h - 4 else 0)
            p.put(xx, yy, LEAF[max(0, min(3, n))])


def topiary(p: Plot, x: int, y: int, r: float = 3.4) -> None:
    """A clipped ball; (x, y) is its foot."""
    p.oval(x + 2.5, y, r + 1, 1.6, SHADE, 0.30)
    cy = y - r
    p.oval(x + 0.5, cy, r + 0.9, r + 0.9, LEAF_LINE)
    p.oval(x + 0.5, cy, r, r, LEAF[1])
    p.oval(x - 0.1, cy - 0.6, r * 0.78, r * 0.76, LEAF[2])
    p.oval(x - 0.8, cy - 1.3, r * 0.40, r * 0.36, LEAF[3])


def tree(p: Plot, x: int, y: int, r: float = 6.0, c: str = "#427a37") -> None:
    """A round street tree; (x, y) is the foot of its trunk."""
    p.oval(x + 3, y, r + 1, 2.4, SHADE, 0.30)
    p.rect(x - 1, y - 6, 3, 6, LEAF_LINE)
    p.rect(x, y - 6, 1, 6, "#6b4a31")
    cy = y - 5 - r
    blobs = ((0, 0, r), (-r * 0.55, r * 0.35, r * 0.7), (r * 0.55, r * 0.3, r * 0.7), (-0.5, -r * 0.45, r * 0.66))
    for dx, dy, br in blobs:
        p.oval(x + 0.5 + dx, cy + dy, br + 1, br + 1, LEAF_LINE)
    for yy in range(int(cy - r * 2), int(cy + r * 2)):
        for xx in range(int(x - r * 2), int(x + r * 2)):
            for dx, dy, br in blobs:
                ox, oy = xx + 0.5 - x - 0.5 - dx, yy + 0.5 - cy - dy
                if math.hypot(ox, oy) <= br:
                    lit = -(ox * 0.62 + oy * 0.78) / br
                    n = 3 if lit > 0.55 else (2 if lit > 0.05 else (1 if lit > -0.45 else 0))
                    leaf = p.rng.random()
                    n += 1 if leaf > 0.94 else (-1 if leaf < 0.12 else 0)
                    p.put(xx, yy, mix(LEAF[max(0, min(3, n))], c, 0.22))
                    break


def flowers(p: Plot, x: int, y: int, w: int, h: int, colours: tuple[str, ...], edging: str = "#b9b4a2") -> None:
    """A bed with a stone edge: clumps of one colour side by side."""
    shadow(p, x + 1, y + h, w, 1)
    p.rect(x, y, w, h, edging)
    p.rect(x, y + h - 1, w, 1, dark(edging, 0.30))
    for yy in range(y + 1, y + h - 1):
        for xx in range(x + 1, x + w - 1):
            p.put(xx, yy, LEAF[1] if p.rng.random() < 0.7 else LEAF[0])
    for row, yy in enumerate(range(y + 1, y + h - 2, 3)):
        for i, xx in enumerate(range(x + 2 + row % 2, x + w - 3, 3)):
            c = colours[(i // 4 + row) % len(colours)]
            p.rect(xx, yy, 2, 2, c)
            p.put(xx, yy, light(c, 0.45))
            p.put(xx + 1, yy + 1, dark(c, 0.20))


def edging(p: Plot, x: int, y: int, w: int, h: int) -> None:
    """A line of set stones round a piece of land, flush with the grass."""
    for xx in range(x, x + w):
        for yy in (y, y + h - 1):
            p.put(xx, yy, "#6f8f62" if (xx - x) % 5 == 4 else "#a9c49a")
    for yy in range(y, y + h):
        for xx in (x, x + w - 1):
            p.put(xx, yy, "#6f8f62" if (yy - y) % 5 == 4 else "#a9c49a")


# --- Things ---------------------------------------------------------------------

CARS = ("#c8503c", "#3f74b0", "#dfe3e4", "#3a4046", "#d39a34", "#4b8f78", "#8f9aa2")


def car(p: Plot, x: int, y: int, c: str, nose_up: bool = True) -> None:
    """A parked car from above and behind, 13 x 20."""
    w, h = 13, 20
    shadow(p, x + 1, y + 2, w + 1, h, 0.34)
    p.rect(x + 1, y, w - 2, h, OUTLINE)
    p.rect(x, y + 2, w, h - 4, OUTLINE)
    p.rect(x + 1, y + 1, w - 2, h - 2, c)
    p.rect(x + 1, y + 1, 1, h - 3, light(c, 0.35))
    p.rect(x + w - 2, y + 2, 1, h - 3, dark(c, 0.30))
    for wy in (3, h - 7):
        p.rect(x - 1, y + wy, 1, 4, "#14171c")
        p.rect(x + w, y + wy, 1, 4, "#14171c")
    glass, shine = "#26343f", "#5f8ea6"
    # Roof between the two windows.
    p.rect(x + 2, y + 6, w - 4, 3, glass)
    p.rect(x + 3, y + 6, 3, 1, shine)
    p.rect(x + 2, y + 9, w - 4, 5, light(c, 0.16))
    p.rect(x + 2, y + 9, w - 4, 1, light(c, 0.38))
    p.rect(x + 2, y + 14, w - 4, 2, glass)
    if nose_up:
        p.rect(x + 2, y + 1, 2, 1, "#f4f1dc")
        p.rect(x + w - 4, y + 1, 2, 1, "#f4f1dc")
        p.rect(x + 2, y + h - 2, 2, 1, "#d2352c")
        p.rect(x + w - 4, y + h - 2, 2, 1, "#d2352c")
    else:
        p.rect(x + 2, y + 1, 2, 1, "#d2352c")
        p.rect(x + w - 4, y + 1, 2, 1, "#d2352c")
        p.rect(x + 2, y + h - 2, 2, 1, "#f4f1dc")
        p.rect(x + w - 4, y + h - 2, 2, 1, "#f4f1dc")


def car_park(p: Plot, x: int, y: int, bays: int, h: int = 22, free: tuple[int, ...] = (), bay: int = 17, ev: bool = False) -> None:
    w = bays * bay + 2
    turf(p, x, y, w, h)
    for i in range(bays + 1):
        p.rect(x + 1 + i * bay - (1 if i == bays else 0), y + 1, 1, h - 3, "#e6e4d8")
    for i in range(bays):
        bx = x + 1 + i * bay
        if i in free:
            if ev:
                p.rect(bx + 6, y + 8, 5, 7, "#4fbf6a", 0.85)
                p.rect(bx + 8, y + 9, 1, 2, "#eafff0")
                p.rect(bx + 7, y + 11, 3, 1, "#eafff0")
                p.rect(bx + 8, y + 12, 1, 2, "#eafff0")
            else:
                p.rect(bx + 5, y + h - 4, 8, 1, "#e6e4d8")
            continue
        car(p, bx + 2, y + 1, CARS[p.rng.randrange(len(CARS))], p.rng.random() < 0.6)


def container(p: Plot, x: int, y: int, c: str, w: int = 24, h: int = 15, fans: int = 3, lamp: str = "#3fd37b") -> None:
    """A mining container, its foot at y."""
    top = y - h
    shadow(p, x + w, top + 3, 3, h - 2)
    shadow(p, x + 2, y, w + 1, 2)
    p.rect(x, top, w, h, OUTLINE)
    p.rect(x + 1, top + 1, w - 2, 4, light(c, 0.22))
    p.rect(x + 1, top + 5, w - 2, h - 6, c)
    p.rect(x + 1, top + 5, w - 2, 1, dark(c, 0.22))
    for xx in range(x + 2, x + w - 1, 3):
        p.rect(xx, top + 6, 1, h - 7, dark(c, 0.14))
    for i in range(fans):
        fx = x + 3 + i * 7
        p.rect(fx, top + 7, 5, 5, "#262c33")
        p.rect(fx + 1, top + 8, 3, 3, "#4d5a64")
        p.put(fx + 2, top + 9, "#9fb0ba")
    p.put(x + w - 3, top + 7, lamp)
    p.spark(x + w - 3, top + 7, lamp)
    p.lamp(x + w - 3, top + 8, 5, lamp, 0.5)


def cooler(p: Plot, x: int, y: int) -> None:
    """A dry cooler with two fans on its back, its foot at y."""
    shadow(p, x + 20, y - 9, 2, 10)
    shadow(p, x + 2, y, 20, 2)
    p.box(x, y - 13, 20, 13, "#8f9ba2")
    p.rect(x + 1, y - 12, 18, 6, "#b6c0c5")
    for fx in (5.5, 14.5):
        p.oval(x + fx, y - 9, 3.6, 2.6, "#3a444c")
        p.oval(x + fx, y - 9, 2.4, 1.6, "#5f6c75")
        p.put(x + fx, y - 9, "#c9d2d6")
    for xx in range(x + 2, x + 18, 2):
        p.rect(xx, y - 5, 1, 4, "#5f6c75")


def transformer(p: Plot, x: int, y: int, c: str = "#7f9077") -> None:
    shadow(p, x + 14, y - 8, 2, 9)
    shadow(p, x + 1, y, 15, 2)
    p.box(x, y - 11, 14, 11, c)
    p.rect(x + 1, y - 10, 12, 2, light(c, 0.3))
    for xx in range(x + 2, x + 12, 2):
        p.rect(xx, y - 7, 1, 5, dark(c, 0.35))
    for xx in (3, 7, 11):
        p.rect(x + xx - 1, y - 15, 2, 4, "#b8674a")
        p.put(x + xx - 1, y - 15, "#e7b49a")
    p.rect(x + 9, y - 5, 3, 3, "#f2c33a")


def tank(p: Plot, x: int, y: int, c: str = "#dfe4e4", h: int = 17, w: int = 11) -> None:
    shadow(p, x + w, y - h + 5, 2, h - 4)
    shadow(p, x + 1, y, w + 1, 2)
    p.rect(x, y - h + 2, w, h - 2, OUTLINE)
    p.oval(x + w / 2, y - h + 2.5, w / 2, 2.6, OUTLINE)
    for i in range(1, w - 1):
        t = i / (w - 1)
        p.rect(x + i, y - h + 2, 1, h - 4, mix(light(c, 0.2), dark(c, 0.34), t))
    p.oval(x + w / 2, y - h + 2.5, w / 2 - 1, 1.7, light(c, 0.25))
    p.rect(x + 1, y - h + 9, w - 2, 1, "#ff8a3a")


def crates(p: Plot, x: int, y: int, many: int = 3) -> None:
    spots = ((0, 0), (10, 0), (5, -7), (20, 0), (15, -7))[:many]
    for dx, dy in sorted(spots, key=lambda s: s[1], reverse=True):
        shadow(p, x + dx + 1, y + dy, 10, 1)
        p.box(x + dx, y + dy - 8, 10, 8, "#b98a55", "#3a2818")
        p.rect(x + dx + 1, y + dy - 7, 8, 1, "#dcb27c")
        p.rect(x + dx + 1, y + dy - 4, 8, 1, "#8a6239")
        p.rect(x + dx + 4, y + dy - 7, 2, 6, "#9a7044")


def drum(p: Plot, x: int, y: int) -> None:
    """A cable drum on its side."""
    p.oval(x + 7, y, 6, 1.6, SHADE, 0.3)
    p.oval(x + 6, y - 5.5, 6.2, 6.0, "#3a2818")
    p.oval(x + 6, y - 5.5, 5.2, 5.0, "#b98a55")
    p.oval(x + 6, y - 5.5, 3.4, 3.2, "#2e3338")
    p.oval(x + 6, y - 5.5, 1.5, 1.4, "#d8b07c")


def skip(p: Plot, x: int, y: int, c: str = "#3f6f5a") -> None:
    shadow(p, x + 1, y, 19, 2)
    p.rect(x, y - 9, 19, 9, OUTLINE)
    p.rect(x + 1, y - 8, 17, 3, "#2b3034")
    for _ in range(9):
        p.put(x + 2 + p.rng.randrange(15), y - 8 + p.rng.randrange(3), p.rng.choice(["#9aa4aa", "#b98a55", "#6f7f88"]))
    p.rect(x + 1, y - 5, 17, 4, c)
    p.rect(x + 1, y - 5, 17, 1, light(c, 0.3))


def bench(p: Plot, x: int, y: int) -> None:
    shadow(p, x + 1, y, 12, 1)
    p.rect(x, y - 5, 12, 2, "#a9713f")
    p.rect(x, y - 5, 12, 1, "#d09a62")
    p.rect(x, y - 2, 12, 1, "#8a5a30")
    p.rect(x + 1, y - 3, 1, 3, "#33383d")
    p.rect(x + 10, y - 3, 1, 3, "#33383d")


def parasol(p: Plot, x: int, y: int, c: str) -> None:
    """A café table under a striped parasol."""
    p.oval(x + 2, y, 7, 2.4, SHADE, 0.30)
    for dx in (-6, 5):
        p.rect(x + dx, y - 3, 3, 3, "#33383d")
        p.rect(x + dx, y - 4, 3, 1, "#d8dcdc")
    p.rect(x, y - 8, 1, 8, "#e4e2d8")
    p.oval(x + 0.5, y - 9, 7.6, 4.6, OUTLINE)
    for yy in range(y - 13, y - 4):
        for xx in range(x - 7, x + 8):
            if ((xx - x) / 6.8) ** 2 + ((yy + 0.5 - y + 9) / 3.8) ** 2 <= 1.0:
                stripe = int((math.atan2(yy + 0.5 - y + 9, xx - x + 0.01) + math.pi) / (math.pi / 4)) % 2
                p.put(xx, yy, c if stripe else "#f4efe2")
    p.put(x, y - 10, "#ffffff")


def bikes(p: Plot, x: int, y: int, n: int = 3) -> None:
    for i in range(n):
        bx = x + i * 7
        for wx in (0, 5):
            p.oval(bx + wx + 0.5, y - 1.5, 1.8, 1.8, "#22262b")
            p.put(bx + wx, y - 2, "#a9b2b6")
        c = ("#d2453a", "#3f74b0", "#e0b12a", "#4b8f58")[(i + p.rng.randrange(4)) % 4]
        p.rect(bx + 1, y - 4, 4, 1, c)
        p.put(bx + 2, y - 3, c)
        p.put(bx + 1, y - 5, "#22262b")
        p.rect(bx + 4, y - 6, 2, 1, "#22262b")


def garden_lamp(p: Plot, x: int, y: int, c: str = "#ffd894") -> None:
    p.rect(x, y - 7, 1, 7, "#2a3036")
    p.rect(x - 1, y - 9, 3, 2, "#2a3036")
    p.put(x, y - 8, "#fff0c0")
    for dx in (-1, 0, 1):
        p.spark(x + dx, y - 8, "#fff0c0")
    p.lamp(x, y - 1, 13, c, 0.62)


def fence(p: Plot, x: int, y: int, w: int, kind: str = "mesh") -> None:
    """A low fence across; y is its foot."""
    shadow(p, x, y, w, 1, 0.22)
    if kind == "picket":
        for xx in range(x, x + w, 3):
            p.rect(xx, y - 6, 2, 6, "#f2eee0")
            p.put(xx, y - 1, "#c9c3b0")
        p.rect(x, y - 4, w, 1, "#dcd6c4")
        return
    for xx in range(x, x + w):
        p.put(xx, y - 8, "#8fb996")
        p.put(xx, y - 1, "#5f8a68")
        for yy in range(y - 7, y - 1):
            p.put(xx, yy, "#cfe6d2", 0.30 if (xx + yy) % 2 == 0 else 0.08)
    for xx in [*range(x, x + w - 4, 10), x + w - 1]:
        p.rect(xx, y - 9, 1, 9, "#3f6148")
        p.put(xx, y - 9, "#a9cfae")


def fence_down(p: Plot, x: int, y: int, h: int, kind: str = "mesh") -> None:
    c, post = ("#f2eee0", "#c9c3b0") if kind == "picket" else ("#8fb996", "#3f6148")
    shadow(p, x + 1, y, 1, h, 0.22)
    p.rect(x, y, 1, h, c)
    for yy in range(y, y + h, 6):
        p.rect(x, yy, 1, 2, post)


def pool(p: Plot, x: int, y: int, w: int, h: int) -> None:
    """A still, stone-edged pool."""
    p.rect(x, y, w, h, "#d6d1be")
    p.rect(x, y + h - 1, w, 1, "#9b9683")
    p.rect(x + 1, y + 1, w - 2, h - 2, "#2f79a5")
    for yy in range(y + 1, y + h - 1):
        for xx in range(x + 1, x + w - 1):
            if (xx * 3 + yy * 7) % 13 == 0:
                p.put(xx, yy, "#8cc8e4")
            elif yy == y + 1:
                p.put(xx, yy, "#1f5c84")


def panels(p: Plot, x: int, y: int, n: int) -> None:
    """A row of ground solar panels, tilted to the light; y is the foot."""
    w = n * 9 + 1
    shadow(p, x + 2, y, w, 2)
    p.rect(x, y - 9, w, 8, "#dfe4e4")
    for i in range(n):
        px = x + 1 + i * 9
        p.rect(px, y - 8, 8, 6, "#1f4f8a")
        p.rect(px, y - 8, 8, 2, "#3f7fc0")
        p.rect(px + 4, y - 8, 1, 6, "#8fb8dc")
        p.rect(px, y - 5, 8, 1, "#6f9ccc")
        p.put(px + 1, y - 7, "#cfe6f6")
    for xx in range(x + 3, x + w, 12):
        p.rect(xx, y - 1, 1, 2, "#6a7278")


# --- The plots --------------------------------------------------------------------

def forecourt(p: Plot, kind: str = "slab", reach: int = 1) -> None:
    """Paving round the building's foot: no more grass under its door sill."""
    pave(p, p.left - reach, p.base - 4, p.right - p.left + reach * 2, 9, kind)


def border(p: Plot, kind: str, sides: bool = True) -> None:
    """What stands between this land and the next."""
    back = 30 if p.h > 130 else 22
    if kind == "hedge":
        if sides:
            hedge_down(p, 8, back, p.base - back + 2)
            hedge_down(p, p.w - 13, back, p.base - back + 2)
        hedge(p, 8, back + 4, p.w - 16, 8)
    else:
        if sides:
            fence_down(p, 9, back, p.base - back + 2, kind)
            fence_down(p, p.w - 10, back, p.base - back + 2, kind)
        fence(p, 9, back + 1, p.w - 18, kind)


def front(p: Plot, side: str, what: str) -> None:
    """The strip between the building and the street, left or right of the
    path to the door."""
    y, low = p.base + 7, p.h - 5
    gap = 12
    x = 8 if side == "l" else p.mid + gap
    w = p.mid - gap - 8 if side == "l" else p.w - 8 - x
    if what == "cars":
        bays = (w - 2) // 17
        at = x if side == "l" else x + w - (bays * 17 + 2)
        car_park(p, at, low - 22, bays, 22, (p.rng.randrange(bays),), ev=p.rng.random() < 0.5)
    elif what == "garden":
        mown(p, x, y, w, low - y)
        hedge(p, x, low, w, 6)
        flowers(p, x + 3, low - 16, w - 6, 8, p.rng.choice([("#f2d16b", "#f4f1e6"), ("#e0669a", "#f4f1e6"), ("#e8573a", "#f2d16b"), ("#9a8fe0", "#f4f1e6")]))
    elif what == "trees":
        mown(p, x, y, w, low - y)
        for i in range(3):
            topiary(p, x + 7 + i * (w - 14) // 2, low - 7, 4.0)
        hedge(p, x, low, w, 5)
    elif what == "loading":
        turf(p, x, y, w, low - y)
        for i in range(0, w - 8, 8):
            p.rect(x + 3 + i, low - 3, 4, 1, "#e2b84a")
        crates(p, x + 5, low - 5, 3)
        drum(p, x + 34, low - 5)
        if w > 62:
            crates(p, x + 50, low - 5, 2)
    elif what == "plaza":
        mown(p, x, y, w, low - y)
        flowers(p, x + 4, y + 4, 24, 8, ("#f2d16b", "#e8573a"))
        pave(p, x + 30, y + 9, 16, 5, "stone")
        bench(p, x + 32, y + 12)
        topiary(p, x + 54, y + 12, 3.4)
    garden_lamp(p, x + w - 2 if side == "l" else x + 1, low - 6)


def side(p: Plot, where: str, what: str) -> None:
    """The strip beside the building, behind its front line."""
    width = p.left - 14
    x = 14 if where == "l" else p.right + 4
    top, low = (38 if p.h > 130 else 28), p.base + 3
    if what == "rigs":
        for i, c in enumerate(("#e3e7e8", "#e3e7e8", "#ff9a3d", "#e3e7e8")):
            y = top + 20 + i * 21
            if y < low:
                pad(p, x - 1, y, width - 2)
                container(p, x, y, c, min(24, width - 3), 15, 2 if width < 26 else 3)
    elif what == "cooling":
        for y in range(top + 20, low, 25):
            pad(p, x - 1, y, 22)
            cooler(p, x, y)
    elif what == "power":
        for i, y in enumerate(range(top + 20, low, 23)):
            pad(p, x + 1, y, 18)
            transformer(p, x + 3, y, "#7f9077" if i % 2 else "#8c979c")
    elif what == "store":
        crates(p, x + 1, top + 22, 3)
        drum(p, x + 4, top + 44)
        if top + 62 < low:
            skip(p, x + 1, top + 62)
        if top + 84 < low:
            crates(p, x + 1, top + 84, 2)
    elif what == "tanks":
        for i, y in enumerate(range(top + 24, low, 25)):
            pad(p, x + 1 + (i % 2) * 7, y, 13)
            tank(p, x + 2 + (i % 2) * 7, y, "#dfe4e4" if i % 2 else "#c9d6d8")
    elif what == "trees":
        for i, y in enumerate(range(top + 22, low + 1, 26)):
            tree(p, x + 7 + (i % 2) * 5, y, 6.0, "#4a8540" if i % 2 else "#427a37")
    elif what == "park":
        mown(p, x, top, width - 2, low - top)
        tree(p, x + 8, top + 24, 6.5)
        bench(p, x + 3, low - 14)
        flowers(p, x + 1, low - 9, width - 6, 8, ("#e0669a", "#f4f1e6"))
    elif what == "bikes":
        turf(p, x, low - 30, width - 2, 30)
        bikes(p, x + 2, low - 18, max(2, width // 9))
        bikes(p, x + 2, low - 6, max(2, width // 9))
        tree(p, x + 9, top + 22, 6.0)
    elif what == "cars":
        turf(p, x, top, 19, low - top)
        for i, y in enumerate(range(top + 2, low - 20, 23)):
            p.rect(x + 1, y - 1, 17, 1, "#e6e4d8")
            if i != 1:
                car(p, x + 3, y, CARS[p.rng.randrange(len(CARS))], True)


def back(p: Plot, what: str) -> None:
    """Behind the building: only its front edge shows over the roof."""
    line = 30 if p.h > 130 else 22
    if what == "trees":
        for i, x in enumerate(range(24, p.w - 16, 22)):
            tree(p, x, line + 14 + (i % 2) * 2, 5.5, "#4a8540" if i % 2 else "#3d7338")


def hq() -> Plot:
    p = Plot("big", 1)
    low = p.h - 5
    # Stone steps to the door between two lawns, with green inlays.
    pave(p, p.mid - 22, p.base - 4, 44, low - p.base + 4, "stone")
    forecourt(p, "stone")
    for x in (4, p.mid + 24):
        mown(p, x, p.base + 5, p.mid - 28, low - p.base - 5)
    for x in (p.mid - 20, p.mid + 19):
        p.rect(x, p.base + 7, 1, low - p.base - 8, "#2fae4a")
        for yy in range(p.base + 7, low - 1):
            p.spark(x, yy, "#39ff14")
    for x in (p.mid - 62, p.mid + 26):
        pool(p, x, p.base + 8, 36, 9)
        flowers(p, x, p.base + 18, 36, 8, ("#f4f1e6", "#7fe06a"))
        p.lamp(x + 18, p.base + 13, 20, "#7fe3ff", 0.40)
    for x in (13, 24, p.w - 25, p.w - 14):
        topiary(p, x, low - 4, 4.2)
    # Formal gardens beside the house; the trophy case stands on the left.
    turf(p, 2, 84, 34, p.base - 82)
    pave(p, 4, 115, 30, 6, "stone")
    flowers(p, 5, 98, 28, 8, ("#f4f1e6", "#7fe06a", "#f2d16b"))
    bench(p, 6, 119)
    bench(p, 21, 119)
    for side_x in (p.right + 5,):
        mown(p, side_x, 40, 30, p.base - 50)
        tree(p, side_x + 9, 66, 6.5)
        tree(p, side_x + 11, 92, 6.5, "#4a8540")
        flowers(p, side_x + 1, p.base - 23, 19, 11, ("#f4f1e6", "#7fe06a", "#f2d16b"))
    hedge(p, 8, 34, p.w - 16, 8)
    hedge_down(p, p.w - 14, 28, p.base - 38)
    back(p, "trees")
    for x in (p.mid - 24, p.mid + 23):
        garden_lamp(p, x, low - 2)
    garden_lamp(p, 6, low - 2)
    garden_lamp(p, p.w - 7, low - 2)
    garden_lamp(p, 19, 120)
    return p


# Fence, back, left side, right side, front left, front right.
RIVALS = [
    ("mesh", "yard", "rigs", "cooling", "cars", "garden"),
    ("hedge", "trees", "cars", "trees", "garden", "garden"),
    ("mesh", "yard", "store", "power", "loading", "cars"),
    ("hedge", "trees", "park", "bikes", "trees", "plaza"),
    ("mesh", "yard", "tanks", "rigs", "cars", "trees"),
    ("hedge", "trees", "trees", "cooling", "plaza", "cars"),
    ("mesh", "yard", "power", "store", "garden", "loading"),
    ("hedge", "trees", "bikes", "cars", "cars", "garden"),
    ("mesh", "yard", "cooling", "tanks", "trees", "cars"),
]


def rival(i: int) -> Plot:
    fence_kind, rear, left, right, fl, fr = RIVALS[i % len(RIVALS)]
    p = Plot("big", 100 + i)
    mown(p, 9, 30, p.w - 18, p.base - 30, 6)
    back(p, rear)
    border(p, fence_kind)
    side(p, "l", left)
    side(p, "r", right)
    forecourt(p)
    front(p, "l", fl)
    front(p, "r", fr)
    return p


# Left side, right side and the hedge or fence, for the nine partners in the
# order they stand in the city. "" keeps a side clear: the player's own
# container and transformer stand there.
PARTNERS = [
    ("power", "panels", "mesh"), ("park", "trees", "hedge"), ("", "store", "mesh"),
    ("tanks", "cars", "hedge"), ("trees", "park", "hedge"), ("cafe", "cafe", "hedge"),
    ("pitch", "bikes", "hedge"), ("tanks", "", "mesh"), ("trees", "cars", "hedge"),
]


def partner(i: int) -> Plot:
    left, right, fence_kind = PARTNERS[i % len(PARTNERS)]
    p = Plot("partner", 200 + i)
    beach = i >= 4
    mown(p, 4, 14, p.w - 8, p.base - 14)
    edging(p, 3, 13, p.w - 6, (p.base - 8 if beach else p.h - 2) - 13)
    # The strips beside a partner's house are 15 pixels wide.
    if fence_kind == "hedge":
        hedge(p, 6, 26, p.w - 12, 8)
    else:
        fence(p, 5, 24, p.w - 10)
    for where, what in (("l", left), ("r", right)):
        x = 7 if where == "l" else p.right + 1
        if what == "panels":
            for y in range(42, p.base + 2, 13):
                panels(p, x, y, 1)
        elif what == "cafe":
            turf(p, x - 1, 46, 17, p.base - 44)
            for y, c in ((66, "#e8573a"), (84, "#3f8f5a"), (102, "#e0b12a")):
                parasol(p, x + 7, y, c)
            p.lamp(x + 8, 84, 18, "#ffb95e", 0.55)
        elif what == "pitch":
            p.rect(x - 2, 38, 19, p.base - 36, "#4f8b40")
            p.rect(x - 1, 39, 17, p.base - 38, "#5f9c45")
            for yy in range(39, p.base + 1, 12):
                p.rect(x - 1, yy, 17, 6, "#558f3e")
            for yy in range(39, p.base + 1):
                p.put(x - 1, yy, "#f0ede0")
                p.put(x + 15, yy, "#f0ede0")
            for xx in range(x - 1, x + 16):
                for yy in (39, 71, p.base):
                    p.put(xx, yy, "#f0ede0")
            p.oval(x + 7.5, 71.5, 4.6, 4.0, "#f0ede0")
            p.oval(x + 7.5, 71.5, 3.6, 3.0, "#5f9c45")
            p.rect(x + 7, 44, 1, 6, "#33383d")
            p.rect(x + 4, 40, 7, 5, "#f4f1e6")
            p.rect(x + 6, 44, 3, 1, "#e8573a")
        elif what == "power":
            for y in (52, 74, 96):
                pad(p, x - 1, y, 16)
                transformer(p, x, y, "#8c979c" if y == 74 else "#7f9077")
        elif what == "tanks":
            for y in (54, 78, 102):
                pad(p, x, y, 13)
                tank(p, x + 1, y, "#dfe4e4" if y == 78 else "#c9d6d8")
        elif what == "store":
            crates(p, x + 2, 50, 1)
            drum(p, x + 1, 68)
            crates(p, x + 2, 84, 1)
            drum(p, x + 1, 102)
        elif what == "cars":
            turf(p, x - 1, 30, 17, p.base - 28)
            for i, y in enumerate((32, 56, 80)):
                p.rect(x, y - 1, 15, 1, "#e6e4d8")
                if i != p.rng.randrange(3):
                    car(p, x + 1, y + 1, CARS[p.rng.randrange(len(CARS))], True)
        elif what == "trees":
            for y, c in ((52, "#427a37"), (78, "#4a8540"), (103, "#427a37")):
                tree(p, x + 7, y, 5.2, c)
        elif what == "park":
            tree(p, x + 7, 54, 5.6, "#4a8540")
            flowers(p, x, 62, 15, 14, ("#e0669a", "#f4f1e6", "#f2d16b"))
            bench(p, x + 1, 92)
            topiary(p, x + 7, 106, 3.4)
        elif what == "bikes":
            tree(p, x + 7, 54, 5.6)
            turf(p, x - 1, 62, 17, p.base - 60)
            bikes(p, x + 1, 76, 2)
            bikes(p, x + 1, 89, 2)
            bikes(p, x + 1, 102, 2)
    forecourt(p)
    low = p.h - 3
    if not beach:
        for x, w in ((6, p.mid - 22), (p.mid + 16, p.mid - 22)):
            hedge(p, x, low, w, 6)
    garden_lamp(p, p.mid - 13, low - 1)
    garden_lamp(p, p.mid + 12, low - 1)
    return p


def service(kind: str) -> Plot:
    p = Plot("service", {"machines": 300, "power": 301, "bank": 302, "land": 303}[kind])
    low = p.h - 2
    wide = p.left - 14
    right = p.right + 4
    if kind == "machines":
        # The ASIC exchange: a goods yard on one side, customers on the other.
        fence(p, 9, 23, p.w - 18)
        fence_down(p, 9, 22, p.base - 20)
        fence_down(p, p.w - 10, 22, p.base - 20)
        turf(p, 12, 30, wide, p.base - 26)
        crates(p, 14, 52, 5)
        crates(p, 16, 76, 3)
        drum(p, 40, 78)
        crates(p, 14, 100, 5)
        car_park(p, right, 30, 2, 24, ())
        car_park(p, right, 54, 2, 24, (1,))
        car_park(p, right, 78, 2, 24, (), ev=True)
        forecourt(p)
    elif kind == "power":
        # The power office is a solar tracker with a field of panels. The west
        # quarter of its land lies under a rival's.
        x0 = 52
        fence(p, x0, 23, p.w - x0 - 9)
        fence_down(p, p.w - 10, 22, p.h - 30)
        fence_down(p, x0, 22, p.h - 30)
        fence(p, x0, p.h - 6, p.mid - 10 - x0)
        fence(p, p.mid + 12, p.h - 6, p.mid - 21)
        turf(p, p.mid - 36, 46, 72, 62)
        for y in range(40, p.h - 12, 18):
            panels(p, p.w - 51, y, 4)
        transformer(p, p.mid - 33, 62, "#8c979c")
        transformer(p, p.mid + 19, 62)
        pave(p, p.mid - 7, 108, 14, p.h - 108, "slab")
    elif kind == "bank":
        # A formal garden: gravel walks, clipped balls, a pool on each side.
        hedge(p, 8, 26, p.w - 16, 8)
        hedge_down(p, 8, 20, p.base - 16)
        hedge_down(p, p.w - 14, 20, p.base - 16)
        for x in (15, right):
            turf(p, x, 32, wide - 3, p.base - 34)
            pool(p, x + 7, 52, wide - 17, 24)
            for dy in (46, 92):
                topiary(p, x + 5, dy, 3.6)
                topiary(p, x + wide - 9, dy, 3.6)
            flowers(p, x + 7, 84, wide - 17, 11, ("#c8503c", "#f4f1e6"))
            p.lamp(x + wide // 2, 64, 20, "#7fd0ff", 0.42)
            garden_lamp(p, x + wide // 2 - 1, 44)
        forecourt(p, "stone", 3)
    else:
        # The land office: a cottage garden behind white pickets.
        fence(p, 9, 23, p.w - 18, "picket")
        fence_down(p, 9, 20, p.base - 18, "picket")
        fence_down(p, p.w - 10, 20, p.base - 18, "picket")
        mown(p, 12, 26, p.w - 24, p.base - 26)
        # Vegetable beds.
        for r in range(4):
            y = 36 + r * 16
            p.rect(14, y, wide - 4, 9, "#6b4a31")
            p.rect(14, y + 8, wide - 4, 1, "#4a3221")
            for x in range(16, 14 + wide - 7, 4):
                p.rect(x, y + 1, 3, 6, LEAF[1])
                p.rect(x, y + 1, 2, 4, LEAF[2])
                p.put(x, y + 1, LEAF[3])
                if r % 2:
                    p.rect(x + 1, y + 4, 2, 2, ("#e8893a", "#d2352c")[r // 2])
        tree(p, right + 10, 54, 8.0, "#6f9a42")
        for _ in range(9):
            p.put(right + 4 + p.rng.randrange(13), 30 + p.rng.randrange(12), "#d2352c")
        tree(p, right + 27, 74, 7.0, "#5f9440")
        flowers(p, right + 1, 84, wide - 6, 11, ("#e0669a", "#f2d16b", "#f4f1e6", "#9a8fe0"), "#8a6b4a")
        bench(p, right + 8, 106)
        forecourt(p)
    if kind != "power":
        for x, w in ((12, p.mid - 28), (p.mid + 16, p.mid - 28)):
            if kind != "land":  # The beach starts here.
                hedge(p, x, low, w, 6)
        garden_lamp(p, p.mid - 15, low - 1)
        garden_lamp(p, p.mid + 14, low - 1)
    return p


# Art pixels a side of the tiles a plot is cut into for drawing.
TILE = 12


def parts(w: int, h: int, used) -> list[tuple[int, int, int, int]]:
    """Rectangles that hold every used pixel and little else."""
    runs: dict[tuple[int, int], list[int]] = {}
    out: list[tuple[int, int, int, int]] = []
    for ty in range(0, h, TILE):
        row: list[tuple[int, int]] = []
        start = None
        for tx in [*range(0, w, TILE), w]:
            full = tx < w and any(used(x, y) for y in range(ty, min(h, ty + TILE)) for x in range(tx, min(w, tx + TILE)))
            if full and start is None:
                start = tx
            elif not full and start is not None:
                row.append((start, min(w, tx)))
                start = None
        for run in list(runs):
            if run not in row:
                top, low = runs.pop(run)
                out.append((run[0], top, run[1] - run[0], low - top))
        for run in row:
            runs.setdefault(run, [ty, ty])[1] = min(h, ty + TILE)
    for run, (top, low) in runs.items():
        out.append((run[0], top, run[1] - run[0], low - top))
    return sorted(out, key=lambda r: (r[1], r[0]))


def plots() -> dict[str, tuple[str, Plot]]:
    out = {"hq": ("big", hq())}
    for i in range(len(RIVALS)):
        out["rival%d" % i] = ("big", rival(i))
    for i in range(len(PARTNERS)):
        out["partner%d" % i] = ("partner", partner(i))
    for kind in ("machines", "power", "bank", "land"):
        out[kind] = ("service", service(kind))
    for name, (size, p) in out.items():
        if name != "power":  # A solar tracker hides nothing behind it.
            tall = 45 if size == "big" else 38
            for y in range(p.base - tall, p.base - 6):
                for x in range(p.left + 7, p.right - 7):
                    p.px[y][x] = (0.0, 0.0, 0.0, 0.0)
    return out


def render() -> dict[str, Image.Image | str]:
    made = plots()
    width = 5 * 192 + 8
    # Shelves: plots of one height side by side, with two clear pixels round
    # each, so no neighbour bleeds in when the camera is between pixels.
    at: dict[str, tuple[int, int]] = {}
    x = y = 2
    tall = 0
    for name, (_size, p) in sorted(made.items(), key=lambda m: (-m[1][1].h, m[0])):
        if x + p.w + 2 > width:
            x, y, tall = 2, y + tall + 2, 0
        at[name] = (x, y)
        x += p.w + 2
        tall = max(tall, p.h)
    height = y + tall + 2
    day = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    night = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    for name, (_size, p) in made.items():
        ox, oy = at[name]
        for yy in range(p.h):
            for xx in range(p.w):
                r, g, b, a = p.px[yy][xx]
                if a > 0:
                    day.putpixel((ox + xx, oy + yy), (int(r + 0.5), int(g + 0.5), int(b + 0.5), int(a * 255 + 0.5)))
        for (xx, yy), (c, a) in p.lamps.items():
            night.putpixel((ox + xx, oy + yy), (*c, int(a * 255 + 0.5)))
    lines = ["extends RefCounted", "",
             "# Made by tools/generate_city_grounds.py together with art/terrain/city_grounds.png.",
             "# The sheet is in art pixels, 2 x 2 in the world. AREA is a plot round its",
             "# building's position, in world pixels.", "",
             "const SCALE := %.1f" % SCALE, "const AREA := {"]
    for size, (rect, _ground, _half) in SIZES.items():
        lines.append('    "%s": Rect2(%.1f, %.1f, %.1f, %.1f),' % (size, *rect))
    lines += ["}", "", "## Size of the plot, and its top left corner on the sheet.", "const PLOTS := {"]
    for name, (size, _p) in made.items():
        lines.append('    "%s": ["%s", %d, %d],' % (name, size, *at[name]))
    for title, const, used_of in (
            ("The parts of each plot that hold something: x, y, width and height, again and\n## again. Lawn and what a building hides are left out, so nothing is drawn there.", "DAY_PARTS",
             lambda p: lambda x, y: p.px[y][x][3] > 0.004),
            ("The same for the lamps.", "NIGHT_PARTS", lambda p: lambda x, y: (x, y) in p.lamps)):
        lines += ["}", "", "## " + title, "const %s := {" % const]
        for name, (_size, p) in made.items():
            flat = [str(v) for rect in parts(p.w, p.h, used_of(p)) for v in rect]
            lines.append('    "%s": [%s],' % (name, ", ".join(flat)))
    lines += ["}", ""]
    return {"city_grounds": day, "city_grounds_night": night, "data": "\n".join(lines)}


def main() -> None:
    made = render()
    folder = Path(sys.argv[sys.argv.index("--preview") + 1]) if "--preview" in sys.argv else None
    for name, picture in made.items():
        if isinstance(picture, Image.Image):
            picture.save((folder or ART) / (name + ".png"))
        elif folder is None:
            DATA_OUT.write_text(picture)
    print("city grounds painted")


if __name__ == "__main__":
    main()
