#!/usr/bin/env python3
"""Paint the world map: one pixel-art country with every region on it.

The board (which region sits in which cell, and which cells a road joins) is
read from Godot/scripts/region_catalog.gd, so the picture follows the game.
Each region has its own kind of land and its own landmarks; roads, a river, a
bay and a coast run through all of them.

Writes, in Godot/art/map
  world_map.png        the country by day, CELL pixels a region
  world_map_night.png  what shines after dark (windows, neon, street lamps),
                       transparent everywhere else
  world_map_bits.png   small moving pieces: turbine blades, steam, a flame,
                       cars and trucks
  minimap.png          one small picture per region, for the corner minimap
and Godot/scripts/world_map_data.gd: where the moving pieces stand.

Run: python3 tools/generate_world_map.py [--preview DIR]
"""
from __future__ import annotations

import math
import random
import re
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
CATALOG = ROOT / "Godot/scripts/region_catalog.gd"
ART = ROOT / "Godot/art/map"
DATA_OUT = ROOT / "Godot/scripts/world_map_data.gd"

# Art pixels a region. The game shows each at 2 x 2 canvas units.
CW, CH = 83, 78
# The road through a region, measured from the top left of its cell. Landmarks
# stand above ROAD_Y; the name plate covers everything from PLATE_Y down.
ROAD_X, ROAD_Y, ROAD_W, PLATE_Y = 8, 46, 4, 52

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


def board() -> tuple[dict[str, tuple[int, int]], list[tuple[str, str]], int, int]:
    text = CATALOG.read_text()
    cells = {m[1]: (int(m[2]), int(m[3])) for m in re.finditer(
        r'"(\w+)": Vector2i\((\d+), (\d+)\)', text[text.index("const GRID_CELL"):text.index("const LINKS")])}
    links_text = text[text.index("const LINKS"):]
    links = re.findall(r'\["(\w+)", "(\w+)"\]', links_text[:links_text.index("]]") + 2])
    cols = int(re.search(r"const GRID_COLS := (\d+)", text)[1])
    rows = int(re.search(r"const GRID_ROWS := (\d+)", text)[1])
    return cells, links, cols, rows


# Five shades of open ground, dark to light, and what grows on it.
LAND = {
    "oldstation": (["#4b4e40", "#565949", "#616452", "#6c6e5b", "#787964"], "dead"),
    "caldera": (["#3b2e2b", "#483833", "#56433b", "#644e43", "#725a4c"], "rock"),
    "cascade": (["#2d5738", "#356540", "#3e7349", "#498152", "#56905c"], "pine"),
    "neonheights": (["#2f4840", "#375348", "#3f5e4f", "#486957", "#537660"], "oak"),
    "northwest": (["#38683a", "#417642", "#4a844a", "#559153", "#62a05e"], "oak"),
    "north": (["#315f3f", "#396d47", "#437b4f", "#4e8957", "#5b9762"], "pine"),
    "northeast": (["#4b6233", "#566f3a", "#627d42", "#6e8b4a", "#7c9955"], "oak"),
    "sunbasin": (["#ab8a4e", "#b89859", "#c5a665", "#d1b472", "#ddc280"], "cactus"),
    "polytech": (["#7d4d36", "#8d5a3f", "#9d6848", "#ad7652", "#bd865e"], "scrub"),
    "westgate": (["#3f6a3a", "#497842", "#54864a", "#5f9353", "#6ca15e"], "oak"),
    "neoncore": (["#2f4840", "#375348", "#3f5e4f", "#486957", "#537660"], "oak"),
    "west": (["#82733b", "#918244", "#a0914d", "#afa058", "#bdae65"], "tuft"),
    "center": (["#3a6335", "#43713c", "#4c7e43", "#558b4a", "#609953"], "oak"),
    "east": (["#3f6640", "#497448", "#538250", "#5e9059", "#6b9e64"], "oak"),
    "gashub": (["#8b7148", "#987e52", "#a58b5c", "#b29867", "#bfa673"], "scrub"),
    "landfill": (["#4a5832", "#55653a", "#617242", "#6d804b", "#7b8e56"], "scrub"),
    "ironworks": (["#4d5f4a", "#586c53", "#64795d", "#708768", "#7e9574"], "oak"),
    "neonfoundry": (["#3d4542", "#48514b", "#535d55", "#5e6960", "#6b766c"], "oak"),
    "southwest": (["#a3824f", "#b0905a", "#bd9d65", "#c9aa71", "#d5b87f"], "cactus"),
    "south": (["#4b6a38", "#567840", "#628648", "#6e9451", "#7ca25d"], "oak"),
    "southeast": (["#3f6640", "#497448", "#538250", "#5e9059", "#6b9e64"], "oak"),
}
SEA = ["#1d4a74", "#235584", "#2b6395", "#3672a4", "#4a88b6"]
FOAM, SAND, WET_SAND = "#c9e4ea", "#d8c48f", "#b39c6a"
OUTLINE = "#151a22"


class Noise:
    """Smooth value noise, the same on every machine."""

    def __init__(self, seed: int):
        self.seed = seed

    def _at(self, x: int, y: int) -> float:
        n = (x * 374761393 + y * 668265263 + self.seed * 974711) & 0xFFFFFFFF
        n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
        return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0

    def __call__(self, x: float, y: float) -> float:
        ix, iy = math.floor(x), math.floor(y)
        fx, fy = x - ix, y - iy
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        top = self._at(ix, iy) * (1 - fx) + self._at(ix + 1, iy) * fx
        low = self._at(ix, iy + 1) * (1 - fx) + self._at(ix + 1, iy + 1) * fx
        return top * (1 - fy) + low * fy


class Picture:
    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.px: list[list[RGB]] = [[(0, 0, 0)] * w for _ in range(h)]
        # What shines at night: colour and strength.
        self.lit: dict[tuple[int, int], tuple[RGB, float]] = {}
        self.water = [[False] * w for _ in range(h)]
        # Ground that trees and bushes stay off.
        self.taken = [[False] * w for _ in range(h)]
        self.rng = random.Random(21)

    def inside(self, x: int, y: int) -> bool:
        return 0 <= x < self.w and 0 <= y < self.h

    def dot(self, x: float, y: float, c: str) -> None:
        x, y = int(x), int(y)
        if self.inside(x, y):
            self.px[y][x] = hx(c)
            self.lit.pop((x, y), None)

    def rect(self, x: float, y: float, w: float, h: float, c: str) -> None:
        for yy in range(int(y), int(y) + int(h)):
            for xx in range(int(x), int(x) + int(w)):
                self.dot(xx, yy, c)

    def box(self, x: int, y: int, w: int, h: int, fill: str, edge: str = OUTLINE) -> None:
        self.rect(x, y, w, h, edge)
        self.rect(x + 1, y + 1, w - 2, h - 2, fill)

    def line(self, x0: float, y0: float, x1: float, y1: float, c: str) -> None:
        n = int(max(abs(x1 - x0), abs(y1 - y0), 1))
        for i in range(n + 1):
            self.dot(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), c)

    def shade(self, x: float, y: float, w: float, h: float, amount: float = 0.36) -> None:
        for yy in range(int(y), int(y) + int(h)):
            for xx in range(int(x), int(x) + int(w)):
                self.shade_dot(xx, yy, amount)

    def shade_dot(self, x: int, y: int, amount: float) -> None:
        if self.inside(x, y):
            r, g, b = self.px[y][x]
            k = 1.0 - amount
            self.px[y][x] = (int(r * k), int(g * k), int(b * (k + amount * 0.18)))

    def oval(self, cx: float, cy: float, rx: float, ry: float, c: str) -> None:
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                if ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2 <= 1.0:
                    self.dot(x, y, c)

    def claim(self, x: float, y: float, w: float, h: float) -> None:
        for yy in range(int(y), int(y) + int(h)):
            for xx in range(int(x), int(x) + int(w)):
                if self.inside(xx, yy):
                    self.taken[yy][xx] = True

    def glow(self, x: float, y: float, c: str, strength: float = 1.0) -> None:
        x, y = int(x), int(y)
        if self.inside(x, y):
            old = self.lit.get((x, y))
            if old is None or old[1] < strength:
                self.lit[(x, y)] = (hx(c), strength)

    def halo(self, cx: float, cy: float, r: float, c: str, strength: float) -> None:
        """Soft light around a lamp or a sign, in three flat steps."""
        for y in range(int(cy - r), int(cy + r) + 1):
            for x in range(int(cx - r), int(cx + r) + 1):
                d = math.hypot(x - cx, y - cy) / r
                if d < 1.0 and (x, y) not in self.lit and self.inside(x, y):
                    step = (1.0, 0.62, 0.30)[min(2, int(d * 3))]
                    self.glow(x, y, c, strength * step)


# --- Pieces -----------------------------------------------------------------

def ground_shadow(p: Picture, x: int, base: int, w: int, h: int) -> None:
    """The afternoon shadow every building throws to the right."""
    reach = max(2, min(7, h // 3))
    for i in range(reach):
        p.shade(x + w + i, base - reach + i, 1, reach - i + 1, 0.34)
    p.shade(x + 1, base, w + 1, 1, 0.34)


def block(p: Picture, x: int, base: int, w: int, h: int, wall: str, roof: str, deep: int = 5,
          trim: str = "", glow: bool = False) -> None:
    """A building seen from the front and a little from above. h is the wall."""
    ground_shadow(p, x, base, w, h + deep)
    top = base - h - deep
    p.rect(x, top, w, h + deep, OUTLINE)
    p.rect(x + 1, top + 1, w - 2, deep - 1, roof)
    p.rect(x + 1, top + 1, w - 2, 1, light(roof, 0.28))
    p.rect(x + w - 2, top + 1, 1, deep - 1, dark(roof, 0.25))
    p.rect(x + 1, base - h, w - 2, h - 1, wall)
    p.rect(x + 1, base - h, w - 2, 1, trim or light(wall, 0.35))
    p.rect(x + 1, base - h + 1, 1, h - 2, light(wall, 0.22))
    p.rect(x + w - 2, base - h + 1, 1, h - 2, dark(wall, 0.28))
    if glow and trim:
        for xx in range(x + 1, x + w - 1):
            p.glow(xx, base - h, trim, 1.0)
    p.claim(x - 1, top - 1, w + 3, h + deep + 3)


def windows(p: Picture, x: int, y: int, cols: int, rows: int, w: int = 2, h: int = 2, gx: int = 1, gy: int = 1,
            glass: str = "#2f6f94", lamp: str = "#ffc76a", share: float = 0.7) -> None:
    for r in range(rows):
        for c in range(cols):
            xx, yy = x + c * (w + gx), y + r * (h + gy)
            p.rect(xx, yy, w, h, glass)
            p.dot(xx, yy, light(glass, 0.42))
            if p.rng.random() < share:
                for j in range(h):
                    for i in range(w):
                        p.glow(xx + i, yy + j, lamp, 1.0 if j == 0 else 0.86)


def door(p: Picture, x: int, base: int, w: int = 3, h: int = 4, c: str = "#28323c") -> None:
    p.rect(x, base - h - 1, w, h, c)
    for j in range(h):
        for i in range(w):
            p.glow(x + i, base - h - 1 + j, "#ffd894", 0.95)
    p.halo(x + w / 2, base, 5, "#ffb95e", 0.34)


def tower(p: Picture, x: int, base: int, w: int, h: int, glass: str, lamp: str = "#ffc76a", neon: str = "",
          deep: int = 3, share: float = 0.55) -> None:
    """A glass high-rise: pale at the top, mullions, a lit crown."""
    ground_shadow(p, x, base, w, h)
    top = base - h - deep
    p.rect(x, top, w, h + deep, OUTLINE)
    p.rect(x + 1, top + 1, w - 2, deep - 1, mix(glass, "#8d99a4", 0.55))
    for yy in range(base - h, base - 1):
        t = (yy - base + h) / max(1, h)
        p.rect(x + 1, yy, w - 2, 1, mix(light(glass, 0.30), dark(glass, 0.18), t))
    for xx in range(x + 1, x + w - 1):
        for yy in range(base - h + 1, base - 3):
            if (yy - base + h) % 3 == 0:
                p.dot(xx, yy, dark(glass, 0.36))
    p.rect(x + 1, base - h, 1, h - 1, light(glass, 0.5))
    p.rect(x + w - 2, base - h, 1, h - 1, dark(glass, 0.42))
    for yy in range(base - h + 1, base - 4, 3):
        for xx in range(x + 2, x + w - 2):
            if p.rng.random() < share:
                p.glow(xx, yy, lamp, 1.0)
                p.glow(xx, yy + 1, lamp, 0.72)
    if neon:
        p.rect(x + 1, base - h, w - 2, 1, neon)
        for xx in range(x + 1, x + w - 1):
            p.glow(xx, base - h, neon, 1.0)
        p.halo(x + w / 2, base - h, w * 0.8, neon, 0.30)
    p.rect(x + 1, base - 3, w - 2, 2, "#1f2a34")
    for xx in range(x + 2, x + w - 2):
        p.glow(xx, base - 3, "#ffe0a0", 0.95)
        p.glow(xx, base - 2, "#ffe0a0", 0.8)
    p.claim(x - 1, top - 1, w + 3, h + deep + 3)


def mast(p: Picture, x: int, base: int, h: int, c: str = "#7c8790", lamp: str = "#ff4a3a") -> None:
    p.rect(x, base - h, 1, h, c)
    p.dot(x, base - h, lamp)
    p.glow(x, base - h, lamp, 1.0)
    p.halo(x, base - h, 2.6, lamp, 0.42)


def stack(p: Picture, x: int, base: int, w: int, h: int, body: str = "#b9b4a8", band: str = "#b9473a") -> None:
    ground_shadow(p, x, base, w, h // 2)
    p.rect(x - 1, base - h - 1, w + 2, h + 1, OUTLINE)
    for yy in range(base - h, base):
        c = band if band and yy - (base - h) < 9 and (yy - (base - h)) // 3 % 2 == 0 else body
        p.rect(x, yy, w, 1, c)
        p.dot(x, yy, light(c, 0.3))
        p.dot(x + w - 1, yy, dark(c, 0.3))
    p.rect(x, base - h, w, 1, "#2a2a2e")
    p.glow(x, base - h + 1, "#ff4a3a", 1.0)
    p.halo(x, base - h + 1, 2.6, "#ff4a3a", 0.4)
    p.claim(x - 2, base - h - 2, w + 4, h + 3)


def cooling_tower(p: Picture, cx: int, base: int, h: int, rb: float, rt: float) -> None:
    ground_shadow(p, int(cx - rb), base, int(rb * 2), h)
    for i in range(h + 1):
        t = i / h
        r = rb + (rt - rb) * (1 - (1 - t) ** 2) - 1.2 * math.sin(t * math.pi)
        y = base - 1 - i
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            u = (x + 0.5 - cx) / r
            if abs(u) > 1.0:
                if abs(x + 0.5 - cx) <= r + 1:
                    p.dot(x, y, OUTLINE)
                continue
            p.dot(x, y, mix("#e2ddd0", "#7d7a78", max(0.0, min(1.0, (u + 0.55) / 1.5))))
    p.oval(cx, base - 1 - h, rt - 0.4, 1.7, "#54555a")
    p.rect(int(cx - rb) + 1, base - 2, int(rb * 2) - 2, 1, "#4b4b50")
    p.claim(cx - rb - 1, base - h - 4, rb * 2 + 3, h + 5)


def oak(p: Picture, x: int, base: int, size: int = 0, c: str = "#3f7a3c") -> None:
    r = 2.6 + size * 0.7
    p.shade(x - 1, base - 1, int(r * 2) + 1, 2, 0.32)
    p.rect(x, base - 3, 1, 3, "#5a4030")
    p.oval(x + 0.5, base - 3 - r, r + 0.9, r + 0.7, dark(c, 0.55))
    p.oval(x + 0.5, base - 3 - r, r, r - 0.1, c)
    p.oval(x - 0.2, base - 3.6 - r, r * 0.62, r * 0.55, light(c, 0.17))


def pine(p: Picture, x: int, base: int, h: int = 8, c: str = "#2f6644") -> None:
    p.shade(x, base - 1, 4, 2, 0.32)
    p.rect(x, base - 1, 1, 1, "#4b3527")
    for i in range(h):
        r = int((i % 3 + i * 0.62) * 0.62) + (0 if i == 0 else 0)
        y = base - 1 - h + i
        for xx in range(x - r - 1, x + r + 2):
            edge = xx < x - r or xx > x + r
            p.dot(xx, y, dark(c, 0.5) if edge else (light(c, 0.16) if xx < x else c if xx == x else dark(c, 0.2)))


def cactus(p: Picture, x: int, base: int, h: int = 6) -> None:
    p.shade(x, base - 1, 4, 1, 0.28)
    p.rect(x, base - h, 1, h, "#4f7a45")
    p.rect(x + 1, base - h, 1, h, "#355a35")
    p.rect(x - 2, base - h + 2, 1, 2, "#4f7a45")
    p.dot(x - 1, base - h + 3, "#4f7a45")
    p.rect(x + 3, base - h + 1, 1, 2, "#355a35")
    p.dot(x + 2, base - h + 2, "#355a35")


def bush(p: Picture, x: int, base: int, c: str) -> None:
    p.rect(x, base - 2, 3, 2, dark(c, 0.28))
    p.rect(x, base - 2, 2, 1, light(c, 0.12))
    p.shade(x + 1, base, 3, 1, 0.24)


def rock(p: Picture, x: int, base: int, c: str) -> None:
    p.rect(x, base - 2, 3, 2, dark(c, 0.35))
    p.rect(x, base - 2, 2, 1, light(c, 0.35))
    p.shade(x + 2, base - 1, 2, 1, 0.25)


def mountain(p: Picture, cx: int, base: int, h: int, spread: float, c: str, snow: float = 0.0, seed: int = 0) -> None:
    """A ridged peak, lit from the left."""
    n = Noise(seed * 31 + 7)
    for i in range(h):
        y = base - i
        t = i / h
        half = spread * (1 - t) ** 0.92 + 0.6
        left = cx - half - 2.6 * (n(i / 4.0, 1.5) - 0.5) * (1 - t)
        right = cx + half + 3.4 * (n(i / 4.0, 9.5) - 0.5) * (1 - t)
        # The crest wanders down from the summit.
        crest = cx + (n(i / 5.0, 4.5) - 0.5) * 7.0 * (1 - t) + half * 0.12
        for x in range(int(left), int(right) + 1):
            # The foot runs out into the ground in tongues, not in a line.
            if i < 5 and n(x / 2.6, 30.5) * 6.5 > i + 1.5:
                continue
            v = n(x / 3.2 + i / 5.0, i / 3.4)
            if x < crest:
                col = light(c, 0.10 + 0.20 * (v > 0.62))
            else:
                col = dark(c, 0.26 + 0.14 * (v > 0.55))
            if snow and t > 1.0 - snow + 0.22 * (n(x / 2.4, seed) - 0.5):
                col = "#eef4f8" if x < crest else "#a9bdd0"
            if x == int(left) or x == int(right):
                col = dark(c, 0.55)
            p.dot(x, y, col)
        p.claim(int(left), y, int(right) - int(left) + 1, 1)


def mesa(p: Picture, x: int, base: int, w: int, h: int, c: str) -> None:
    ground_shadow(p, x, base, w, h)
    for i in range(h):
        y = base - 1 - i
        inset = int(2.4 * (i / h)) if i < h - 2 else 2
        band = light(c, 0.16) if (i // 2) % 3 == 1 else (dark(c, 0.16) if (i // 2) % 3 == 2 else c)
        for xx in range(x + inset, x + w - inset):
            side = xx > x + w * 0.66
            p.dot(xx, y, dark(band, 0.28) if side else band)
        p.dot(x + inset, y, dark(c, 0.5))
        p.dot(x + w - inset - 1, y, dark(c, 0.55))
    p.rect(x + 2, base - h - 2, w - 4, 2, light(c, 0.30))
    p.rect(x + 2, base - h - 3, w - 4, 1, dark(c, 0.45))
    p.claim(x, base - h - 3, w, h + 3)


def container(p: Picture, x: int, base: int, w: int, h: int, c: str, lamp: str = "") -> None:
    p.shade(x + 1, base, w + 1, 1, 0.34)
    p.shade(x + w, base - h + 1, 2, h, 0.34)
    p.rect(x, base - h, w, h, OUTLINE)
    p.rect(x + 1, base - h + 1, w - 2, h - 2, c)
    p.rect(x + 1, base - h + 1, w - 2, 1, light(c, 0.32))
    for xx in range(x + 2, x + w - 1, 2):
        p.rect(xx, base - h + 2, 1, h - 3, dark(c, 0.20))
    if lamp:
        p.dot(x + 1, base - 2, lamp)
        p.glow(x + 1, base - 2, lamp, 1.0)
        p.halo(x + 1, base - 2, 2.6, lamp, 0.4)
    p.claim(x, base - h, w + 2, h + 1)


def pylon(p: Picture, x: int, base: int, h: int = 13, c: str = "#6d7780") -> None:
    p.line(x - 2, base, x, base - h, c)
    p.line(x + 2, base, x, base - h, dark(c, 0.2))
    p.rect(x - 3, base - h + 3, 7, 1, c)
    p.rect(x - 2, base - h + 6, 5, 1, c)
    p.claim(x - 3, base - h, 7, h + 1)


def wire(p: Picture, x0: int, y0: int, x1: int, y1: int, sag: float = 2.0) -> None:
    n = max(1, abs(x1 - x0))
    for i in range(n + 1):
        t = i / n
        y = y0 + (y1 - y0) * t + sag * 4 * t * (1 - t)
        p.shade_dot(round(x0 + (x1 - x0) * t), round(y), 0.42)


def bend(x: int, y0: int) -> int:
    """How far a road across the map leaves its line: 0 to 2 pixels south.
    It is straight at every crossing."""
    t = ((x - ROAD_X) % CW) / CW
    if t < 0.12 or t > 0.94:
        return 0
    kind = ((x - ROAD_X) // CW * 5 + y0) % 3
    return int(round((1.0 - math.cos(2 * math.pi * t * (1 if kind else 2))) * (1.0 if kind != 2 else 0.6)))


def sway(x0: int, y: int) -> int:
    """The same for a road down the map: 0 to 4 pixels either way."""
    t = ((y - ROAD_Y) % CH) / CH
    if t < 0.12 or t > 0.94:
        return 0
    way = 1 if (x0 // CW + (y - ROAD_Y) // CH) % 2 else -1
    return int(round(way * 2.4 * math.sin(2 * math.pi * t)))


# --- The country --------------------------------------------------------------

class Country:
    def __init__(self) -> None:
        self.cells, self.links, self.cols, self.rows = board()
        self.p = Picture(self.cols * CW, self.rows * CH)
        self.warp_x, self.warp_y = Noise(3), Noise(5)
        self.soft, self.fine = Noise(11), Noise(17)
        self.at_cell = {cell: name for name, cell in self.cells.items()}
        # Moving pieces, in art pixels: kind, x, y.
        self.moving: list[tuple[str, int, int]] = []

    def origin(self, name: str) -> tuple[int, int]:
        c, r = self.cells[name]
        return c * CW, r * CH

    def region_at(self, x: int, y: int) -> str:
        wx = x + 13 * (self.warp_x(x / 17, y / 17) - 0.5) + 5 * (self.warp_x(x / 5, y / 5) - 0.5)
        wy = y + 13 * (self.warp_y(x / 17, y / 17) - 0.5) + 5 * (self.warp_y(x / 5, y / 5) - 0.5)
        c = max(0, min(self.cols - 1, int(wx // CW)))
        r = max(0, min(self.rows - 1, int(wy // CH)))
        return self.at_cell[(c, r)]

    # Water: the coast on the right, Neon Bay, the river from the dam, a lake.
    def sea_depth(self, x: int, y: int) -> float:
        """How far inside the water a point is, in pixels (negative on land)."""
        wob = 7 * (self.soft(x / 11, y / 11) - 0.5) + 3 * (self.fine(x / 4, y / 4) - 0.5)
        w, h = self.p.w, self.p.h
        depth = -99.0
        # The eastern coast starts south of the Energy Tech Park.
        t = max(0.0, min(1.0, (y - (CH - 12)) / 34.0))
        coast = w + 6 - 27 * t - 9 * max(0.0, min(1.0, (y - 2 * CH) / 20.0))
        depth = max(depth, x - coast + wob)
        # Neon Bay: a channel up from the south that opens in front of the city.
        bay_x = 3 * CW - 5
        channel = 9.5 - abs(x - bay_x + 3 * math.sin(y / 13.0)) if y > CH + 26 else -99.0
        depth = max(depth, channel + wob * 0.7)
        round_bay = 1.0 - math.hypot((x - (bay_x - 1)) / 17.0, (y - (CH + 31)) / 17.0)
        depth = max(depth, round_bay * 15.0 + wob * 0.8)
        # The river from Cascade Dam into the bay.
        depth = max(depth, self.river(x, y))
        # Partner Ridge's lake.
        nx, ny = self.origin("north")
        lake = 1.0 - math.hypot((x - nx - 68) / 11.5, (y - ny - 37) / 6.5)
        depth = max(depth, lake * 7.0 + wob * 0.35)
        return depth

    def river(self, x: int, y: int) -> float:
        ox, oy = self.origin("cascade")
        course = ((50, 38), (62, 40), (73, 42), (79, 47), (80, 58), (77, 70), (79, 84), (76, 100))
        near = 99.0
        for (ax, ay), (bx, by) in zip(course, course[1:]):
            ax, ay, bx, by = ax + ox, ay + oy, bx + ox, by + oy
            t = max(0.0, min(1.0, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2)))
            near = min(near, math.hypot(x - ax - (bx - ax) * t, y - ay - (by - ay) * t))
        return 2.9 - near

    def ground(self, x: int, y: int) -> None:
        """Bare land, painted over whatever was there."""
        if self.p.inside(x, y):
            ramp = LAND[self.region_at(x, y)][0]
            v = self.soft(x / 12, y / 9) * 0.6 + self.fine(x / 3.6, y / 2.8) * 0.4
            self.p.dot(x, y, ramp[max(0, min(4, int(v * 6.4 - 0.7)))])

    def land(self) -> None:
        p = self.p
        for y in range(p.h):
            for x in range(p.w):
                depth = self.sea_depth(x, y)
                region = self.region_at(x, y)
                ramp = LAND[region][0]
                nx, ny = self.origin("north")
                fresh = self.river(x, y) > -4 or (nx + 45 < x < nx + CW + 12 and y < ny + 50)
                if depth > 0:
                    p.water[y][x] = True
                    p.taken[y][x] = True
                    v = self.soft(x / 9 + 40, y / 3.2) * 0.55 + self.fine(x / 5, y / 2.0) * 0.45
                    level = 3.5 - min(3.0, depth / 4.5) + (v - 0.5) * 1.9
                    c = SEA[max(0, min(4, int(round(level))))]
                    if fresh:
                        c = SEA[4] if depth < 0.9 or v > 0.66 else SEA[3]
                    elif depth < 1.3:
                        c = FOAM if self.fine(x / 2.5, y / 2.5) > 0.42 else SEA[4]
                    p.dot(x, y, c)
                    continue
                v = self.soft(x / 12, y / 9) * 0.6 + self.fine(x / 3.6, y / 2.8) * 0.4
                if LAND[region][1] in ("cactus", "scrub") and region != "landfill":
                    # Wind-combed sand.
                    v = v * 0.7 + 0.3 * (0.5 + 0.5 * math.sin(y * 1.1 + 4.0 * self.soft(x / 14, y / 20)))
                c = ramp[max(0, min(4, int(v * 6.4 - 0.7)))]
                if depth > -3.2:
                    if fresh:
                        c = dark(ramp[0], 0.18) if depth > -1.2 else c
                    else:
                        c = WET_SAND if depth > -1.3 else SAND
                    if depth > -1.3:
                        p.taken[y][x] = True
                p.dot(x, y, c)
        # Tufts and pebbles, so the ground is not only patches of colour.
        rng = random.Random(99)
        for _ in range(p.w * p.h // 34):
            x, y = rng.randrange(p.w), rng.randrange(p.h)
            if p.taken[y][x]:
                continue
            ramp = LAND[self.region_at(x, y)][0]
            if rng.random() < 0.55:
                p.dot(x, y, dark(ramp[0], 0.10))
                p.dot(x, y - 1, ramp[4])
            else:
                p.dot(x, y, light(ramp[4], 0.12))

    def road_cells(self) -> tuple[list[tuple[int, int, int]], list[tuple[int, int, int]]]:
        across, down = [], []
        for a, b in self.links:
            (ac, ar), (bc, br) = self.cells[a], self.cells[b]
            if ar == br:
                across.append((min(ac, bc) * CW + ROAD_X, ar * CH + ROAD_Y, abs(ac - bc) * CW))
            else:
                down.append((ac * CW + ROAD_X, min(ar, br) * CH + ROAD_Y, abs(ar - br) * CH))
        return across, down

    def roads(self) -> None:
        p = self.p
        across, down = self.road_cells()
        kerb, tar, line = "#a3a08f", "#3a3f46", "#e2b84a"
        cells: dict[tuple[int, int], str] = {}
        # In the last column the street runs on past the front doors.
        streets = [(x0 + (self.cols - 1) * CW, y0, 40) for x0, y0, _l in across if x0 < CW]
        for x0, y0, length in across + streets:
            for x in range(x0, x0 + length + ROAD_W):
                for i in range(ROAD_W):
                    cells[(x, y0 + bend(x, y0) + i)] = kerb if i in (0, ROAD_W - 1) else tar
        for x0, y0, length in down:
            for y in range(y0, y0 + length + ROAD_W):
                for i in range(ROAD_W):
                    spot = (x0 + sway(x0, y) + i, y)
                    if cells.get(spot) != tar:
                        cells[spot] = kerb if i in (0, ROAD_W - 1) else tar
        # The way through a crossing has no kerb.
        for name in self.cells:
            ox, oy = self.origin(name)
            x, y = ox + ROAD_X, oy + ROAD_Y
            for i in range(1, ROAD_W - 1):
                for j in range(ROAD_W):
                    if (x + i, y - 1) in cells and j == 0:
                        cells[(x + i, y)] = tar
                    if (x + i, y + ROAD_W) in cells and j == ROAD_W - 1:
                        cells[(x + i, y + j)] = tar
        bridges = []
        for (x, y), c in cells.items():
            if p.inside(x, y):
                if p.water[y][x]:
                    bridges.append((x, y))
                p.dot(x, y, c)
                p.taken[y][x] = True
        for x0, y0, length in across + streets:
            for x in range(x0 + ROAD_W + 3, x0 + length - 1, 7):
                p.rect(x, y0 + bend(x, y0) + 1, 3, 1, line)
        for x0, y0, length in down:
            for y in range(y0 + ROAD_W + 3, y0 + length - 1, 7):
                p.rect(x0 + sway(x0, y) + 1, y, 1, 3, line)
        # Bridges: pale rails, and piers with their shadow on the water.
        for x, y in bridges:
            if cells[(x, y)] == kerb:
                p.dot(x, y, "#d5d3c4")
            below = y + 1
            if (x, below) not in cells and p.inside(x, below) and p.water[below][x]:
                pier = x % 7 < 2
                p.dot(x, below, "#8c8a7e" if pier else "#1a3c5c")
                if p.inside(x, below + 1) and p.water[below + 1][x]:
                    p.dot(x, below + 1, "#6d6c64" if pier else "#1a3c5c")
        for x0, y0, length in across + streets:
            for x in range(x0 + 20, x0 + length - 4, 14):
                yy = y0 + bend(x, y0)
                p.glow(x, yy, "#ffdf9a", 1.0)
                p.halo(x, yy + 1, 4.2, "#ffbe66", 0.42)
        for x0, y0, length in down:
            for y in range(y0 + 40, y0 + length - 8, 14):
                xx = x0 + sway(x0, y)
                p.glow(xx, y, "#ffdf9a", 1.0)
                p.halo(xx + 1, y, 4.2, "#ffbe66", 0.36)

    def trees(self) -> None:
        p = self.p
        rng = random.Random(7)
        spots = []
        for _ in range(4200):
            x, y = rng.randrange(3, p.w - 3), rng.randrange(8, p.h - 1)
            region = self.region_at(x, y)
            kind = LAND[region][1]
            woods = self.soft(x / 15 + 90, y / 13)
            want = {"oak": 0.055, "pine": 0.15, "cactus": 0.035, "scrub": 0.055, "dead": 0.045, "rock": 0.06, "tuft": 0.03}[kind]
            if kind in ("oak", "pine"):
                want *= 0.25 + 2.6 * max(0.0, woods - 0.42)
            if rng.random() > want * 2.0:
                continue
            reach = {"oak": 5, "pine": 4}.get(kind, 3)
            box = [(xx, yy) for xx in range(x - reach, x + reach + 1) for yy in range(y - reach * 2, y + 2)]
            if any(not p.inside(a, b) or p.taken[b][a] for a, b in box):
                continue
            if any(abs(x - a) < reach and abs(y - b) < reach for a, b, _r, _k in spots):
                continue
            spots.append((x, y, region, kind))
        spots.sort(key=lambda s: s[1])
        for x, y, region, kind in spots:
            ramp = LAND[region][0]
            if kind == "oak":
                oak(p, x, y, rng.randrange(2), rng.choice(["#3b7439", "#447f3f", "#356b38"]))
            elif kind == "pine":
                pine(p, x, y, rng.randrange(7, 10), rng.choice(["#2c6141", "#2a5a43", "#346b45"]))
            elif kind == "cactus":
                cactus(p, x, y, rng.randrange(5, 8)) if rng.random() < 0.5 else bush(p, x, y, "#8f8f52")
            elif kind == "scrub":
                bush(p, x, y, rng.choice(["#7d8a4c", "#6c7d45"])) if rng.random() < 0.7 else rock(p, x, y, ramp[2])
            elif kind == "tuft":
                bush(p, x, y, "#8c8a45")
            elif kind == "dead":
                p.line(x, y, x, y - 5, "#4c4238")
                p.line(x, y - 3, x - 2, y - 5, "#4c4238")
                p.line(x, y - 4, x + 2, y - 6, "#4c4238")
            else:
                rock(p, x, y, ramp[2])

    def glints(self) -> list[tuple[int, int]]:
        rng = random.Random(4)
        out: list[tuple[int, int]] = []
        while len(out) < 26:
            x, y = rng.randrange(self.p.w - 3), rng.randrange(self.p.h)
            # Not under a name plate, and with water all round.
            if y % CH < PLATE_Y - 4 and self.sea_depth(x, y) > 2.4 and self.p.water[y][x] and self.p.water[y][x + 2]:
                out.append((x, y))
        return out

    def move(self, kind: str, x: int, y: int) -> None:
        self.moving.append((kind, x, y))

    # --- Landmarks, one method a region. (0, 0) is the cell's top left. ---

    def draw_oldstation(self, x: int, y: int) -> None:
        p = self.p
        for cx, h, s in ((4, 13, 15), (30, 10, 17), (66, 14, 18)):
            mountain(p, x + cx, y + 13, h, s, "#5d6054", 0.0, cx)
        # The ash pond.
        p.oval(x + 27, y + 38, 11.5, 5.0, "#3c4038")
        p.oval(x + 27, y + 38, 10.5, 4.2, "#8d9088")
        p.oval(x + 25, y + 37, 6.0, 1.6, "#a5a79d")
        p.claim(x + 15, y + 32, 25, 12)
        stack(p, x + 52, y + 34, 4, 27)
        stack(p, x + 61, y + 34, 4, 27)
        block(p, x + 44, y + 42, 29, 13, "#6b6a66", "#54555a", 7)
        windows(p, x + 47, y + 32, 7, 2, 2, 2, 1, 1, "#39434a", "#ffb95e", 0.12)
        p.rect(x + 66, y + 30, 5, 4, "#4a4b4e")
        p.line(x + 28, y + 30, x + 45, y + 24, "#3f4146")
        p.line(x + 28, y + 31, x + 45, y + 25, "#7a7466")
        p.rect(x + 32, y + 29, 1, 6, "#4c4e52")
        p.rect(x + 39, y + 27, 1, 9, "#4c4e52")
        door(p, x + 56, y + 42, 4, 5)
        pylon(p, x + 77, y + 42, 15)
        wire(p, x + 77, y + 30, x + 82, y + 33, 0.3)

    def draw_caldera(self, x: int, y: int) -> None:
        p = self.p
        mountain(p, x + 12, y + 20, 14, 16, "#5b463d", 0.0, 3)
        mountain(p, x + 74, y + 22, 13, 15, "#5b463d", 0.0, 4)
        mountain(p, x + 45, y + 36, 38, 30, "#654a40", 0.0, 9)
        # The top blown off, a crater, and lava running down.
        for yy in range(y - 3, y + 6):
            for xx in range(x + 34, x + 58):
                self.ground(xx, yy)
        p.oval(x + 45, y + 7, 9.0, 3.0, "#2b1c1c")
        p.oval(x + 45, y + 7.3, 7.6, 2.1, "#d5502a")
        p.oval(x + 45, y + 7.5, 6.0, 1.5, "#ff9a3a")
        p.oval(x + 45, y + 7.5, 3.4, 0.9, "#ffe08a")
        flows = [(42, 9, 37, 30), (48, 9, 54, 23), (45, 9, 46, 17)]
        for x0, y0, x1, y1 in flows:
            for i in range(y1 - y0 + 1):
                t = i / (y1 - y0)
                xx = x + x0 + (x1 - x0) * t + 1.8 * math.sin(i * 0.7 + x0)
                p.rect(xx, y + y0 + i, 2 if t < 0.55 else 1, 1, mix("#ffb03a", "#d5402a", t))
                p.glow(xx, y + y0 + i, mix("#ffc85a", "#ff5a2a", t), 1.0)
                p.halo(xx, y + y0 + i, 3.4, "#ff5a2a", 0.30)
        for xx in range(39, 52):
            p.glow(x + xx, y + 7, "#ffb04a", 1.0)
            p.glow(x + xx, y + 8, "#ff8a3a", 1.0)
        p.halo(x + 45, y + 5, 13, "#ff6a2a", 0.36)
        # The geothermal plant at its foot, on pipes from the steam wells.
        p.rect(x + 17, y + 41, 24, 1, "#c9ced2")
        p.rect(x + 17, y + 42, 24, 1, "#5c6468")
        for wx in (18, 26):
            p.rect(x + wx, y + 36, 3, 5, "#aab2b6")
            p.rect(x + wx, y + 36, 1, 5, "#dfe4e6")
            self.move("steam", x + wx + 1, y + 36)
        block(p, x + 38, y + 44, 26, 7, "#cfd3d0", "#8f999c", 5, "#ff7a4a", True)
        windows(p, x + 41, y + 39, 5, 1, 2, 2, 1)
        door(p, x + 57, y + 44, 3, 4)
        for i in range(3):
            p.oval(x + 43 + i * 7, y + 34, 2.4, 1.5, "#4e575c")
        self.move("steam", x + 45, y + 5)
        self.move("steam", x + 50, y + 33)

    def draw_cascade(self, x: int, y: int) -> None:
        p = self.p
        mountain(p, x + 6, y + 26, 25, 17, "#66747a", 0.42, 1)
        mountain(p, x + 27, y + 24, 22, 15, "#5d6c72", 0.36, 2)
        mountain(p, x + 77, y + 26, 26, 16, "#66747a", 0.44, 5)
        # The reservoir between the hills, held by the dam.
        for yy in range(y + 6, y + 20):
            t = (yy - y - 6) / 14.0
            half = 9 + 11 * t
            for xx in range(int(x + 50 - half), int(x + 52 + half)):
                v = self.fine(xx / 5.0, yy / 1.7)
                p.dot(xx, yy, SEA[4] if v > 0.72 else (SEA[3] if v > 0.40 else SEA[2]))
                if p.inside(xx, yy):
                    p.water[yy][xx] = True
            p.dot(x + 50 - half, yy, "#c9b98c")
            p.dot(x + 51 + half, yy, "#c9b98c")
        p.claim(x + 26, y + 4, 50, 38)
        ground_shadow(p, x + 28, y + 37, 46, 16)
        for i in range(46):
            bow = int(round(3.4 * math.sin(math.pi * i / 45.0)))
            top, low = y + 18 + bow, y + 33 + bow
            xx = x + 28 + i
            for yy in range(top, low + 1):
                t = (yy - top) / (low - top)
                c = mix("#d9d6c8", "#8f9294", t)
                if i % 9 == 0:
                    c = dark(c, 0.16)
                p.dot(xx, yy, c)
            p.dot(xx, top, "#f1eee0")
            p.dot(xx, top + 1, "#5f666b")
            p.dot(xx, low, "#4c5458")
            if i % 6 == 3:
                p.glow(xx, top, "#ffe3a6", 1.0)
                p.halo(xx, top, 3.2, "#ffc26a", 0.4)
        p.rect(x + 27, y + 17, 2, 17, OUTLINE)
        p.rect(x + 74, y + 17, 2, 17, OUTLINE)
        # Three spillways into the river.
        for sx in (44, 50, 56):
            bow = int(round(3.4 * math.sin(math.pi * (sx - 28) / 45.0)))
            for yy in range(y + 21 + bow, y + 37 + bow):
                for i in range(4):
                    v = self.fine((x + sx + i) / 1.3, yy / 4.0)
                    p.dot(x + sx + i, yy, "#ffffff" if v > 0.55 else "#bfe0ee")
        p.oval(x + 52, y + 39, 12.5, 3.6, SEA[3])
        for _ in range(26):
            p.dot(x + 42 + p.rng.randrange(20), y + 37 + p.rng.randrange(4), p.rng.choice(["#ffffff", "#d7edf4", SEA[4]]))
        block(p, x + 30, y + 43, 11, 5, "#d5d8d2", "#7f8b90", 3)
        windows(p, x + 32, y + 39, 3, 1, 2, 2, 1)
        for tx, tb, th in ((16, 32, 9), (21, 35, 10), (15, 41, 9), (25, 42, 8), (78, 34, 9)):
            pine(p, x + tx, y + tb, th)

    def draw_neonheights(self, x: int, y: int) -> None:
        p = self.p
        self._paving(x + 15, y + 27, 66, 18, "#4b5058")
        tower(p, x + 20, y + 38, 11, 22, "#4a5f9a", "#c9b0ff", "#b48cff")
        tower(p, x + 66, y + 38, 12, 20, "#51689c", "#ffc76a", "#6fd3ff")
        tower(p, x + 33, y + 40, 13, 32, "#5a55a0", "#ffd890", "#b48cff")
        mast(p, x + 39, y + 5, 5)
        tower(p, x + 51, y + 41, 13, 26, "#3f6fa6", "#9fdcff", "#ff7ad0")
        # A chip on a billboard.
        p.box(x + 53, y + 3, 9, 9, "#171326", "#b48cff")
        p.rect(x + 55, y + 5, 5, 5, "#ff7ad0")
        p.rect(x + 56, y + 6, 3, 3, "#ffe0f4")
        p.rect(x + 57, y + 12, 1, 2, "#6b7280")
        for i in range(9):
            for j in range(9):
                if i in (0, 8) or j in (0, 8):
                    p.glow(x + 53 + i, y + 3 + j, "#b48cff", 1.0)
                elif 2 <= i <= 6 and 2 <= j <= 6:
                    p.glow(x + 53 + i, y + 3 + j, "#ffe0f4" if 3 <= i <= 5 and 3 <= j <= 5 else "#ff7ad0", 1.0)
        p.halo(x + 57, y + 7, 9, "#b48cff", 0.34)
        block(p, x + 14, y + 44, 16, 6, "#5d6078", "#454a5e", 3, "#ff7ad0", True)
        windows(p, x + 16, y + 40, 4, 1, 2, 2, 1, 1, "#7db7d8", "#ffd890", 1.0)
        block(p, x + 65, y + 44, 15, 6, "#565f75", "#454a5e", 3, "#6fd3ff", True)
        windows(p, x + 67, y + 40, 4, 1, 2, 2, 1, 1, "#7db7d8", "#ffd890", 1.0)

    def _paving(self, x: int, y: int, w: int, h: int, c: str) -> None:
        p = self.p
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                if p.inside(xx, yy) and not p.water[yy][xx]:
                    seam = (xx - x) % 6 == 0 or (yy - y) % 5 == 0
                    p.dot(xx, yy, dark(c, 0.14) if seam else c)
        p.claim(x, y, w, h)

    def draw_northwest(self, x: int, y: int) -> None:
        p = self.p
        for tx, tb in ((17, 13), (26, 11), (35, 14), (68, 12), (76, 14)):
            oak(p, x + tx, y + tb, 1)
        self._paving(x + 15, y + 22, 64, 23, "#8b9690")
        for bx, bb in ((17, 28), (17, 43)):
            block(p, x + bx, y + bb, 26, 7, "#dfe5e8", "#a9b6bd", 7, "#b48cff", True)
            for i in range(4):
                p.oval(x + bx + 4.5 + i * 6, y + bb - 10, 2.2, 1.7, "#5a6870")
                p.dot(x + bx + 4 + i * 6, y + bb - 10, "#c3ced4")
            windows(p, x + bx + 3, y + bb - 5, 7, 1, 2, 2, 1, 1, "#7f8ff0", "#a99bff", 1.0)
        # The ring building with a garden in the middle.
        cx, cy = x + 60, y + 30
        p.oval(cx + 1.5, cy + 2.5, 15.0, 11.0, dark("#8b9690", 0.35))
        p.oval(cx, cy, 15.0, 10.6, OUTLINE)
        p.oval(cx, cy + 0.6, 14.0, 9.8, "#7488c8")
        p.oval(cx, cy - 1.6, 14.0, 8.6, "#e6ebee")
        p.oval(cx, cy - 1.6, 12.6, 7.4, "#c2ccd2")
        p.oval(cx, cy - 0.6, 7.6, 4.6, OUTLINE)
        p.oval(cx, cy - 0.1, 6.8, 3.9, "#56954f")
        oak(p, int(cx) - 2, int(cy) + 3, 0)
        oak(p, int(cx) + 3, int(cy) + 2, 0)
        for i in range(-12, 13, 2):
            yy = cy + 0.6 + 8.6 * math.sqrt(max(0.0, 1 - (i / 14.0) ** 2))
            p.dot(cx + i, yy - 0.6, "#a9d4ff")
            p.glow(cx + i, yy - 0.6, "#b7a4ff", 1.0)
        # A satellite dish.
        p.rect(x + 49, y + 13, 1, 6, "#6a747c")
        p.oval(x + 49, y + 11, 4.4, 3.4, OUTLINE)
        p.oval(x + 49, y + 11, 3.6, 2.7, "#e8edf0")
        p.oval(x + 50, y + 12, 2.0, 1.4, "#9fabb3")
        p.line(x + 49, y + 11, x + 53, y + 7, "#7b858c")
        p.claim(x + 41, y + 3, 18, 17)

    def draw_north(self, x: int, y: int) -> None:
        p = self.p
        for cx, h, s, snow in ((10, 19, 17, 0.38), (36, 25, 21, 0.44), (64, 21, 18, 0.42)):
            mountain(p, x + cx, y + 25, h, s, "#667984", snow, cx)
        for tx, tb, th in ((15, 27, 8), (20, 29, 9), (54, 27, 8), (58, 29, 9), (74, 27, 8), (79, 30, 9), (66, 28, 8)):
            pine(p, x + tx, y + tb, th)
        self._paving(x + 17, y + 38, 38, 7, "#a7a594")
        tower(p, x + 20, y + 42, 11, 23, "#3f8fb4", "#ffd890", "#8fd3ff")
        tower(p, x + 43, y + 42, 10, 19, "#3a86a4", "#ffd890", "#8fd3ff")
        tower(p, x + 31, y + 44, 12, 31, "#4a9cc4", "#ffe0a0", "#8fd3ff")
        mast(p, x + 37, y + 11, 4)
        for i in range(5):
            p.dot(x + 62 + i * 3, y + 37 + (i % 2), "#9fd0e4")

    def draw_northeast(self, x: int, y: int) -> None:
        p = self.p
        for cx, h, s in ((10, 12, 20), (44, 14, 24), (76, 12, 18)):
            mountain(p, x + cx, y + 15, h, s, "#5c7044", 0.0, cx + 2)
        self._paving(x + 15, y + 33, 64, 12, "#9a9a88")
        cooling_tower(p, x + 25, y + 40, 24, 9.0, 6.0)
        cooling_tower(p, x + 45, y + 41, 24, 9.0, 6.0)
        self.move("cloud", x + 25, y + 13)
        self.move("cloud", x + 45, y + 14)
        # The reactor dome.
        block(p, x + 57, y + 44, 21, 9, "#d8dbd2", "#a4aba8", 3, "#c6f26b", True)
        p.oval(x + 63.5, y + 31.5, 6.4, 6.0, OUTLINE)
        p.oval(x + 63.5, y + 31.5, 5.4, 5.0, "#dfe2da")
        p.oval(x + 61.8, y + 29.6, 2.4, 2.0, "#f7f8f2")
        p.rect(x + 57, y + 33, 14, 1, "#8d948f")
        windows(p, x + 60, y + 39, 5, 1, 2, 2, 1)
        stack(p, x + 73, y + 34, 2, 22, "#c9c6ba", "#c6503e")
        self.move("flame", x + 74, y + 12)
        p.halo(x + 74, y + 10, 8, "#ff9a3a", 0.45)

    def draw_sunbasin(self, x: int, y: int) -> None:
        p = self.p
        mesa(p, x + 14, y + 14, 22, 9, "#b5794c")
        mesa(p, x + 58, y + 12, 24, 8, "#b07247")
        # The sun tower and its glare.
        p.rect(x + 45, y + 4, 4, 20, OUTLINE)
        p.rect(x + 46, y + 5, 2, 18, "#d9d2c0")
        p.rect(x + 45, y + 4, 4, 4, "#fff6c8")
        for dx, dy in ((0, -4), (-4, -2), (5, -2), (-5, 2), (6, 2)):
            p.dot(x + 46 + dx, y + 5 + dy, "#fff0a8")
        p.glow(x + 46, y + 4, "#ff5a3a", 1.0)
        p.halo(x + 46, y + 4, 2.6, "#ff5a3a", 0.4)
        p.shade(x + 49, y + 21, 5, 3, 0.25)
        p.claim(x + 40, y, 14, 25)
        # Rows of panels that lean towards the light.
        for r in range(3):
            for c in range(4):
                px, py = x + 15 + c * 16 + (r % 2) * 1, y + 23 + r * 8
                w = 14
                p.shade(px + 2, py + 5, w, 2, 0.30)
                for i in range(w):
                    for j in range(5):
                        edge = j in (0, 4) or i in (0, w - 1)
                        c1 = "#2a5fa0" if (i % 4 != 0 and j != 2) else "#7fb1dc"
                        if not edge and i - j * 2 in (4, 5):
                            c1 = "#8fc4ec"
                        p.dot(px + i, py + j, "#b4bfc4" if edge else c1)
                p.claim(px, py, w + 2, 7)
        p.rect(x + 78, y + 24, 1, 16, "#8c7a50")

    def draw_polytech(self, x: int, y: int) -> None:
        p = self.p
        mesa(p, x + 12, y + 18, 27, 15, "#b45f3c")
        mesa(p, x + 49, y + 15, 32, 13, "#a95838")
        mesa(p, x + 34, y + 21, 22, 11, "#c06a43")
        # The green quad with paths.
        for yy in range(y + 26, y + 45):
            for xx in range(x + 14, x + 79):
                edge = 1.2 * (self.fine(xx / 3, yy / 3) - 0.5)
                if abs((xx - x - 46) / 33.0) ** 3 + abs((yy - y - 36) / 10.0) ** 3 < 1 + edge * 0.4:
                    v = self.fine(xx / 4 + 7, yy / 3)
                    p.dot(xx, yy, "#5f9a50" if v > 0.6 else ("#528a47" if v > 0.3 else "#477c3f"))
        p.claim(x + 13, y + 24, 67, 21)
        p.rect(x + 44, y + 37, 4, 9, "#d6c8a2")
        # Main hall: a dome between two wings.
        block(p, x + 28, y + 38, 36, 8, "#e6d8b4", "#a8553c", 5, "#fbf1d4")
        windows(p, x + 31, y + 32, 4, 1, 2, 3, 1, 1, "#4f7f95")
        windows(p, x + 50, y + 32, 4, 1, 2, 3, 1, 1, "#4f7f95")
        block(p, x + 41, y + 39, 10, 11, "#efe3c4", "#d9c89c", 2, "#fff8e2")
        p.oval(x + 46, y + 25, 5.4, 4.8, OUTLINE)
        p.oval(x + 46, y + 25.4, 4.4, 4.0, "#3f9db0")
        p.oval(x + 44.6, y + 24, 1.7, 1.6, "#9fe0ea")
        p.rect(x + 46, y + 17, 1, 4, "#e9e2c8")
        p.glow(x + 46, y + 17, "#7fe3ff", 1.0)
        for xx in (42, 44, 47, 49):
            p.rect(x + xx, y + 30, 1, 7, "#c4b48c")
        door(p, x + 45, y + 39, 2, 5)
        # The clock tower.
        block(p, x + 69, y + 42, 8, 22, "#dcc79a", "#a8553c", 4, "#f6e7bf")
        p.oval(x + 73, y + 25, 2.5, 2.5, "#f8f4e4")
        p.rect(x + 72, y + 23, 1, 2, "#2b2b30")
        p.rect(x + 73, y + 25, 1, 1, "#2b2b30")
        for i in range(-2, 2):
            for j in range(-2, 2):
                p.glow(x + 73 + i, y + 25 + j, "#fff1c0", 1.0)
        p.halo(x + 73, y + 25, 5, "#ffd88a", 0.36)
        windows(p, x + 71, y + 31, 2, 2, 1, 3, 2, 2, "#4f7f95")
        block(p, x + 15, y + 42, 11, 7, "#e0cfa6", "#a8553c", 4, "#f6e7bf")
        windows(p, x + 17, y + 37, 3, 1, 2, 2, 1, 1, "#4f7f95")
        for tx, tb in ((32, 44), (38, 45), (54, 45), (61, 44)):
            oak(p, x + tx, y + tb, 0, "#4a8a42")

    def draw_westgate(self, x: int, y: int) -> None:
        p = self.p
        self._paving(x + 14, y + 30, 50, 15, "#a19f90")
        tower(p, x + 15, y + 32, 10, 20, "#5d7f8f", "#ffd890")
        tower(p, x + 27, y + 30, 11, 24, "#7a8a96", "#ffd890", "#64ff8c")
        tower(p, x + 40, y + 31, 10, 18, "#4f7f92", "#ffd890")
        tower(p, x + 52, y + 33, 9, 22, "#647f90", "#ffd890")
        # The newsroom mast.
        p.line(x + 56, y + 7, x + 56, y - 1, "#c2c9ce")
        p.dot(x + 56, y + 1, "#d24a3a")
        p.glow(x + 56, y, "#ff4a3a", 1.0)
        # The exchange: steps, columns, a pediment and a ticker.
        bx, base = x + 25, y + 44
        ground_shadow(p, bx, base, 28, 16)
        p.rect(bx, base - 14, 28, 14, OUTLINE)
        p.rect(bx + 1, base - 13, 26, 12, "#d9d2bb")
        for i in range(7):
            c = bx + 2 + i * 4
            p.rect(c, base - 9, 2, 7, "#f6f0db")
            p.rect(c + 1, base - 9, 1, 7, "#bdb497")
            p.rect(c + 2, base - 9, 2, 7, "#4a4a48")
            for j in range(7):
                p.glow(c + 2, base - 9 + j, "#ffcf80", 0.9)
                p.glow(c + 3, base - 9 + j, "#ffcf80", 0.7)
        for i in range(7):
            p.rect(bx + 2 + i * 2, base - 15 - i, 24 - i * 4, 1, "#efe8d0" if i else "#c5bc9e")
            p.dot(bx + 1 + i * 2, base - 15 - i, OUTLINE)
            p.dot(bx + 26 - i * 2, base - 15 - i, OUTLINE)
        p.rect(bx + 1, base - 13, 26, 3, "#10151a")
        for i in range(24):
            if (i * 7) % 5 != 0:
                p.dot(bx + 2 + i, base - 12 + (i // 3) % 2, "#64ff8c")
                p.glow(bx + 2 + i, base - 12 + (i // 3) % 2, "#64ff8c", 1.0)
        p.halo(bx + 14, base - 11, 11, "#64ff8c", 0.26)
        p.rect(bx - 1, base - 1, 30, 1, "#c9c1a6")
        p.claim(bx - 1, base - 23, 32, 24)
        block(p, x + 14, y + 44, 9, 7, "#a8644a", "#7f4a38", 3)
        windows(p, x + 16, y + 39, 2, 1, 2, 3, 1)

    def draw_neoncore(self, x: int, y: int) -> None:
        p = self.p
        self._paving(x + 14, y + 25, 66, 20, "#4d535b")
        tower(p, x + 17, y + 34, 9, 21, "#356f86", "#ffd890", "#64ff8c")
        tower(p, x + 69, y + 35, 10, 23, "#3d6a90", "#ffd890", "#ffb347")
        tower(p, x + 28, y + 37, 11, 28, "#2f7f92", "#bfffd6", "#64ff8c")
        tower(p, x + 57, y + 38, 11, 30, "#41688e", "#ffd890", "#7fe3ff")
        # The tallest building on the map, with a stepped crown.
        tower(p, x + 41, y + 40, 14, 31, "#2c8a78", "#e2ffd0", "#64ff8c")
        tower(p, x + 44, y + 9, 8, 6, "#35a088", "#e2ffd0", "#64ff8c", 2)
        mast(p, x + 48, y + 2, 4, "#c7d2d8", "#64ff8c")
        # Shops along the street.
        for bx, w, c, neon in ((16, 14, "#5b5564", "#ff7ad0"), (31, 12, "#4f6066", "#64ff8c"), (55, 12, "#5f5a56", "#ffb347"), (68, 12, "#4f5a68", "#7fe3ff")):
            block(p, x + bx, y + 45, w, 5, c, dark(c, 0.25), 3, neon, True)
            windows(p, x + bx + 2, y + 42, (w - 3) // 3, 1, 2, 2, 1, 1, "#7db7d8", "#ffe0a0", 1.0)

    def draw_west(self, x: int, y: int) -> None:
        p = self.p
        # Four markets in one picture: snow, river valley, plains and oil.
        for cx, h, s in ((18, 15, 18), (41, 11, 16)):
            mountain(p, x + cx, y + 15, h, s, "#77808a", 0.72, cx + 1)
        mountain(p, x + 72, y + 13, 10, 18, "#8c7a4c", 0.0, 40)
        for r in range(4):
            for i in range(17 - r):
                c = "#c9b04e" if (i + r) % 2 else "#a48f3c"
                p.rect(x + 63 + i, y + 18 + r * 2, 1, 2, c)
        p.claim(x + 62, y + 17, 20, 9)
        for tx, tb in ((20, 34), (36, 31), (54, 33)):
            p.shade(x + tx + 1, y + tb, 7, 1, 0.3)
            p.rect(x + tx, y + tb - 18, 1, 19, "#f4f6f6")
            p.rect(x + tx + 1, y + tb - 16, 1, 17, "#8b9298")
            p.rect(x + tx - 1, y + tb - 5, 1, 6, "#c9ced0")
            p.rect(x + tx - 1, y + tb - 19, 4, 2, "#dfe4e6")
            p.claim(x + tx - 8, y + tb - 26, 17, 28)
            p.glow(x + tx, y + tb - 18, "#ff5a4a", 1.0)
            p.halo(x + tx, y + tb - 18, 2.6, "#ff5a4a", 0.38)
            self.move("blades", x + tx, y + tb - 18)
        # Mining containers on their pad, and a pumpjack beside them.
        self._paving(x + 14, y + 35, 40, 10, "#8d8a78")
        for i, c in enumerate(("#e3e7e8", "#e3e7e8", "#ff9a3d")):
            container(p, x + 16 + i * 13, y + 44, 11, 7, c, "#4dffa0")
        p.line(x + 66, y + 43, x + 70, y + 32, "#5a3f34")
        p.line(x + 74, y + 43, x + 70, y + 32, "#5a3f34")
        p.line(x + 62, y + 34, x + 78, y + 30, "#c2502f")
        p.line(x + 62, y + 35, x + 78, y + 31, "#8f3823")
        p.rect(x + 60, y + 33, 3, 5, "#c2502f")
        p.rect(x + 76, y + 31, 4, 5, "#4a4e54")
        p.rect(x + 61, y + 38, 1, 6, "#3a3d42")
        p.rect(x + 63, y + 43, 14, 1, "#4a4035")
        p.claim(x + 59, y + 28, 22, 17)

    def draw_center(self, x: int, y: int) -> None:
        p = self.p
        self._paving(x + 14, y + 40, 66, 5, "#a9a898")
        # Rival halls left and right, your headquarters in the middle.
        block(p, x + 15, y + 40, 17, 9, "#7b848c", "#5f6870", 7, "#ffb347", True)
        windows(p, x + 17, y + 34, 4, 1, 3, 3, 1, 1, "#3c4650", "#4dffa0", 1.0)
        stack(p, x + 17, y + 26, 2, 8, "#8f979d", "")
        stack(p, x + 27, y + 26, 2, 8, "#8f979d", "")
        block(p, x + 63, y + 40, 17, 9, "#7b848c", "#5f6870", 7, "#b48cff", True)
        windows(p, x + 65, y + 34, 4, 1, 3, 3, 1, 1, "#3c4650", "#4dffa0", 1.0)
        block(p, x + 41, y + 20, 13, 6, "#6f7a83", "#55606a", 4, "#39ff14", True)
        windows(p, x + 43, y + 16, 3, 1, 2, 2, 1, 1, "#4fb0d0", "#ffd890", 1.0)
        mast(p, x + 43, y + 11, 6)
        mast(p, x + 51, y + 11, 6, "#7c8790", "#39ff14")
        block(p, x + 34, y + 44, 27, 21, "#c5cdd1", "#56616a", 7, "#39ff14", True)
        windows(p, x + 37, y + 26, 7, 2, 2, 4, 1, 3, "#2f7da0", "#ffc76a", 0.9)
        p.rect(x + 35, y + 38, 25, 1, "#3fd37b")
        for xx in range(35, 60):
            p.glow(x + xx, y + 38, "#39ff14", 0.9)
        door(p, x + 45, y + 44, 5, 5)
        for tx, tb in ((20, 13), (28, 16), (66, 14), (75, 17), (61, 19)):
            oak(p, x + tx, y + tb, 1)

    def draw_east(self, x: int, y: int) -> None:
        p = self.p
        # The quay.
        for yy in range(y + 22, y + 45):
            for xx in range(x + 14, x + 60):
                p.dot(xx, yy, dark("#9b9c92", 0.14) if (xx - x) % 8 == 0 or (yy - y) % 6 == 0 else "#9b9c92")
                if p.inside(xx, yy):
                    p.water[yy][xx] = False
            p.rect(x + 60, yy, 2, 1, "#5e6266" if yy % 5 else "#23272c")
        p.claim(x + 14, y + 20, 48, 26)
        colors = ("#c8503c", "#3f74b0", "#4b8f58", "#d39a34", "#8a5aa8", "#d8dcdd")
        k = 0
        for row in range(3):
            for col in range(3 if row else 2):
                container(p, x + 16 + col * 10, y + 30 + row * 7, 10, 6, colors[k % 6])
                k += 1
        # The ship at the quay, bow to the south.
        sx, top, low = x + 64, y + 13, y + 45
        for yy in range(top, low):
            t = (yy - top) / (low - top)
            half = 5.0 if t < 0.78 else 5.0 * math.sqrt(max(0.0, 1 - ((t - 0.78) / 0.22) ** 2))
            for xx in range(int(sx + 5 - half), int(sx + 6 + half)):
                edge = abs(xx - sx - 5) >= half - 1
                p.dot(xx, yy, "#24303c" if edge else "#8d3a34")
        p.rect(sx + 2, top + 1, 7, 5, "#e9edee")
        p.rect(sx + 2, top + 4, 7, 1, "#33556b")
        for xx in range(sx + 2, sx + 9):
            p.glow(xx, top + 4, "#ffe0a0", 1.0)
        for row in range(5):
            for col in range(2):
                c = colors[(row * 2 + col * 3 + 1) % 6]
                p.rect(sx + 2 + col * 4, top + 8 + row * 4, 3, 3, c)
                p.rect(sx + 2 + col * 4, top + 8 + row * 4, 3, 1, light(c, 0.3))
        # Two gantry cranes that reach over the ship.
        p.claim(x + 42, y, 34, 46)
        for cy in (20, 34):
            yy = y + cy
            p.rect(x + 47, yy - 11, 28, 2, OUTLINE)
            p.rect(x + 47, yy - 12, 28, 2, "#e8573a")
            p.rect(x + 47, yy - 12, 28, 1, "#ff9a7a")
            for lx in (50, 57):
                p.rect(x + lx, yy - 10, 2, 13, "#d14a30")
                p.rect(x + lx + 1, yy - 10, 1, 13, "#8f2f20")
            p.rect(x + 50, yy - 4, 9, 1, "#d14a30")
            p.line(x + 54, yy - 17, x + 47, yy - 12, "#b9c0c4")
            p.line(x + 54, yy - 17, x + 74, yy - 12, "#b9c0c4")
            p.rect(x + 54, yy - 17, 1, 5, "#d14a30")
            p.rect(x + 68, yy - 10, 1, 4, "#dfe4e6")
            p.glow(x + 54, yy - 17, "#ff4a3a", 1.0)
            for lx in (50, 58, 66, 74):
                p.glow(x + lx, yy - 12, "#ffe9b0", 1.0)
                p.halo(x + lx, yy - 11, 3.6, "#ffcf80", 0.36)
        # The lighthouse on its hill.
        p.oval(x + 27, y + 17, 9.0, 4.0, "#3f6a40")
        p.oval(x + 26, y + 16, 7.0, 2.8, "#6b9e64")
        p.rect(x + 25, y + 2, 5, 14, OUTLINE)
        for i in range(12):
            c = "#d2453a" if i // 3 % 2 else "#f4f1e8"
            p.rect(x + 26, y + 4 + i, 3, 1, c)
            p.dot(x + 28, y + 4 + i, dark(c, 0.25))
        p.rect(x + 25, y + 1, 5, 3, "#ffe9a0")
        p.rect(x + 25, y, 5, 1, "#7b2f28")
        for i in range(5):
            p.glow(x + 25 + i, y + 2, "#fff2c0", 1.0)
        p.halo(x + 27, y + 2, 8, "#ffe9a0", 0.42)
        p.claim(x + 17, y, 19, 21)

    def draw_gashub(self, x: int, y: int) -> None:
        p = self.p
        mesa(p, x + 14, y + 11, 20, 6, "#a87a4e")
        mesa(p, x + 60, y + 12, 21, 7, "#a37248")
        self._paving(x + 14, y + 34, 65, 11, "#96907c")
        # Pipelines come in from three sides.
        for x0, y0, x1, y1 in ((14, 22, 40, 22), (52, 19, 82, 19), (40, 22, 40, 34)):
            steps = max(abs(x1 - x0), abs(y1 - y0))
            for i in range(steps + 1):
                xx, yy = x + x0 + (x1 - x0) * i // steps, y + y0 + (y1 - y0) * i // steps
                if y0 == y1:
                    p.rect(xx, yy, 1, 3, "#c79a3c")
                    p.dot(xx, yy, "#f2cf76")
                    p.dot(xx, yy + 2, "#7f5f24")
                    p.shade_dot(xx, yy + 3, 0.3)
                else:
                    p.rect(xx, yy, 3, 1, "#c79a3c")
                    p.dot(xx, yy, "#f2cf76")
                    p.dot(xx + 2, yy, "#7f5f24")
        for sx, sy in ((22, 21), (32, 21), (60, 18), (70, 18)):
            p.rect(x + sx, y + sy, 2, 5, "#5f5a50")
        p.claim(x + 14, y + 18, 68, 9)
        # Round gas holders.
        for cx in (24, 42, 60):
            ground_shadow(p, x + cx - 7, y + 41, 14, 10)
            for lx in (-5, 0, 5):
                p.rect(x + cx + lx, y + 35, 1, 7, "#5f666a")
            p.oval(x + cx + 0.5, y + 32.5, 7.8, 7.6, OUTLINE)
            p.oval(x + cx + 0.5, y + 32.5, 6.8, 6.6, "#b7bfc2")
            p.oval(x + cx - 0.3, y + 31.6, 5.6, 5.3, "#e4e8e8")
            p.oval(x + cx - 2.0, y + 29.8, 2.2, 1.8, "#ffffff")
            p.rect(x + cx - 6, y + 33, 14, 1, "#ff9f4a")
            for i in range(-6, 8):
                p.glow(x + cx + i, y + 33, "#ff9f4a", 1.0)
            p.halo(x + cx, y + 33, 9, "#ff9f4a", 0.20)
            p.claim(x + cx - 9, y + 23, 20, 20)
        stack(p, x + 74, y + 42, 2, 27, "#b7b2a4", "#c6503e")
        self.move("flame", x + 75, y + 15)
        p.halo(x + 75, y + 13, 8, "#ff9a3a", 0.45)

    def draw_landfill(self, x: int, y: int) -> None:
        p = self.p
        # A terraced hill: grass on the closed steps, black cover on the open one.
        for i, (rx, ry, cy, c) in enumerate(((31, 14, 29, "#5a6b36"), (25, 11, 23, "#677a3f"), (18, 8, 17, "#75894a"), (11, 5, 12, "#3f3f3c"))):
            p.oval(x + 44, y + cy + 2, rx, ry, dark(c, 0.42))
            p.oval(x + 44, y + cy, rx, ry, c)
            p.oval(x + 38, y + cy - ry * 0.35, rx * 0.55, ry * 0.42, light(c, 0.10))
        p.claim(x + 13, y + 5, 64, 40)
        for _ in range(34):
            xx, yy = p.rng.randrange(36, 53), p.rng.randrange(9, 15)
            p.dot(x + xx, y + yy, p.rng.choice(["#c9cdd0", "#7f9fb8", "#b86a4c", "#d2b35a", "#2b2b2b"]))
        # The bulldozer on top.
        p.box(x + 46, y + 4, 9, 6, "#e8a92c")
        p.rect(x + 48, y + 2, 4, 3, "#33404a")
        p.rect(x + 46, y + 9, 9, 2, "#25262a")
        p.rect(x + 44, y + 5, 2, 6, "#8f9599")
        # Gas wells and the pipe that gathers them.
        for wx, wy in ((22, 27), (33, 21), (57, 22), (67, 28)):
            p.rect(x + wx, y + wy - 5, 2, 5, "#e9ecea")
            p.dot(x + wx + 1, y + wy - 5, "#d2453a")
            p.shade(x + wx + 2, y + wy - 1, 2, 1, 0.3)
        p.line(x + 23, y + 27, x + 34, y + 33, "#dfe5df")
        p.line(x + 34, y + 21, x + 34, y + 33, "#dfe5df")
        p.line(x + 58, y + 22, x + 52, y + 34, "#dfe5df")
        p.line(x + 68, y + 28, x + 53, y + 34, "#dfe5df")
        self._paving(x + 14, y + 36, 65, 9, "#8c8b7c")
        for i in range(3):
            container(p, x + 28 + i * 12, y + 44, 10, 7, "#5f8a4a", "#ffb347")
            p.rect(x + 35 + i * 12, y + 34, 1, 3, "#4c5458")
            self.move("steam", x + 35 + i * 12, y + 34)
        # The recycler, with old machines piled outside.
        block(p, x + 64, y + 44, 15, 8, "#8fae62", "#66804a", 4, "#e6f5a8")
        door(p, x + 67, y + 44, 6, 5)
        p.oval(x + 20, y + 42, 6.0, 3.0, "#4b5257")
        for _ in range(16):
            p.dot(x + 15 + p.rng.randrange(11), y + 39 + p.rng.randrange(5), p.rng.choice(["#c4ccd0", "#8f9aa0", "#4b8f58", "#2f3438"]))

    def draw_ironworks(self, x: int, y: int) -> None:
        p = self.p
        for tx, tb in ((16, 6), (24, 5), (41, 5), (50, 6)):
            oak(p, x + tx, y + tb, 1)
        # Two tracks behind the works, and over the bay to Neon Foundry.
        for ty in (16, 22):
            for xx in range(x + 13, x + CW + 14):
                wet = p.inside(xx, y + ty + 4) and p.water[y + ty + 4][xx]
                p.rect(xx, y + ty - 1, 1, 5, "#4f3f33" if (xx - x) % 3 == 0 else ("#6d6459" if wet else "#7d7667"))
                if wet:
                    p.dot(xx, y + ty + 4, "#8c8a7e" if (xx - x) % 6 < 2 else "#1a3c5c")
            p.rect(x + 13, y + ty, CW + 1, 1, "#c4c9cc")
            p.rect(x + 13, y + ty + 2, CW + 1, 1, "#9aa0a4")
            p.rect(x + 13, y + ty - 2, 2, 5, "#d2453a")
            p.dot(x + 13, y + ty, "#f4f6f4")
            p.dot(x + 14, y + ty, "#f4f6f4")
            p.claim(x + 12, y + ty - 2, CW + 3, 8)
        # A freight train.
        for i, c in enumerate(("#7a4a3a", "#3f6f9c", "#6f7a50")):
            xx = x + 17 + i * 14
            p.box(xx, y + 10, 13, 7, c)
            p.rect(xx + 1, y + 11, 11, 1, light(c, 0.3))
            p.rect(xx + 2, y + 17, 3, 1, "#1b1d21")
            p.rect(xx + 8, y + 17, 3, 1, "#1b1d21")
            p.rect(xx + 13, y + 15, 1, 1, "#1b1d21")
        xx = x + 59
        p.box(xx, y + 9, 17, 8, "#ff9a3d")
        p.rect(xx + 1, y + 10, 15, 1, "#ffd0a0")
        p.rect(xx + 1, y + 13, 15, 1, "#2b2f36")
        p.rect(xx + 11, y + 10, 4, 3, "#2f6f94")
        p.rect(xx + 2, y + 17, 4, 1, "#1b1d21")
        p.rect(xx + 11, y + 17, 4, 1, "#1b1d21")
        p.claim(x + 14, y + 6, 66, 12)
        p.glow(xx + 16, y + 13, "#fff2c0", 1.0)
        p.halo(xx + 18, y + 13, 6, "#ffe9a0", 0.45)
        for i in range(4):
            p.glow(xx + 11 + i, y + 11, "#ffe0a0", 1.0)
        # The works: brick, with a saw-tooth roof.
        bx, base, w = x + 17, y + 44, 48
        ground_shadow(p, bx, base, w, 18)
        p.rect(bx, base - 11, w, 11, OUTLINE)
        p.rect(bx + 1, base - 10, w - 2, 9, "#9a5a44")
        for yy in range(base - 9, base - 1, 2):
            for xx in range(bx + 1 + (yy // 2) % 2, bx + w - 1, 4):
                p.dot(xx, yy, "#824835")
        for i in range(6):
            tx = bx + i * 8
            for j in range(8):
                high = int(j * 6 / 7)
                p.rect(tx + j, base - 11 - high, 1, high + 1, mix("#5a646c", "#8b969e", j / 7))
                p.dot(tx + j, base - 12 - high, OUTLINE)
            p.rect(tx + 7, base - 17, 1, 7, OUTLINE)
            p.rect(tx + 6, base - 16, 1, 5, "#8fd0e8")
            p.rect(tx + 5, base - 15, 1, 4, "#5a9cb8")
            for j in range(5):
                p.glow(tx + 6, base - 16 + j, "#ffd890", 1.0)
                p.glow(tx + 5, base - 15 + min(j, 3), "#ffd890", 0.75)
        windows(p, bx + 3, base - 8, 5, 1, 4, 3, 1, 1, "#4f7f95", "#ffb95e", 0.9)
        for dx in (30, 38):
            p.rect(bx + dx, base - 8, 7, 7, "#d7a03c")
            p.rect(bx + dx, base - 8, 7, 1, "#f2cf76")
            for yy in range(base - 6, base - 1, 2):
                p.rect(bx + dx, yy, 7, 1, "#a87a2a")
        p.claim(bx - 1, base - 19, w + 4, 20)
        stack(p, x + 14, y + 42, 3, 17, "#8f5442", "")
        self.move("steam", x + 15, y + 24)

    def draw_neonfoundry(self, x: int, y: int) -> None:
        p = self.p
        self._paving(x + 14, y + 29, 66, 16, "#565453")

        def loft(bx: int, base: int, w: int, h: int, brick: str, neon: str) -> None:
            block(p, bx, base, w, h, brick, "#4a4744", 4, neon, bool(neon))
            for yy in range(base - h + 2, base - 1, 3):
                p.rect(bx + 1, yy, w - 2, 1, dark(brick, 0.14))
            windows(p, bx + 2, base - h + 2, (w - 3) // 4, (h - 6) // 5, 3, 3, 1, 2, "#6fa3b4", "#ffb95e", 0.7)

        loft(x + 17, y + 36, 17, 20, "#8f4f3c", "")
        loft(x + 60, y + 36, 18, 18, "#84503f", "#ffb347")
        loft(x + 36, y + 38, 21, 25, "#a35c43", "#ff7a1a")
        # Water tanks on the roofs.
        for tx, tb in ((21, 14), (41, 11), (70, 16)):
            p.rect(x + tx, y + tb - 2, 1, 3, "#3b3431")
            p.rect(x + tx + 4, y + tb - 2, 1, 3, "#3b3431")
            p.rect(x + tx - 1, y + tb - 8, 7, 6, OUTLINE)
            p.rect(x + tx, y + tb - 7, 5, 5, "#8a6242")
            p.rect(x + tx, y + tb - 7, 1, 5, "#b08259")
            p.rect(x + tx + 1, y + tb - 9, 3, 1, "#5d4433")
            p.dot(x + tx + 2, y + tb - 10, "#5d4433")
        stack(p, x + 51, y + 15, 3, 15, "#9a5a44", "")
        self.move("steam", x + 52, y + 0)
        # Workshops on the street, with the furnace door open.
        block(p, x + 14, y + 44, 22, 7, "#6d6a68", "#504e4d", 4, "#ffb347", True)
        p.rect(x + 18, y + 38, 8, 5, "#ffcf5a")
        p.rect(x + 20, y + 39, 4, 4, "#fff2b0")
        for i in range(8):
            for j in range(5):
                p.glow(x + 18 + i, y + 38 + j, "#ffb03a" if i in (0, 7) else "#ffe08a", 1.0)
        p.halo(x + 22, y + 43, 9, "#ff8a2e", 0.5)
        block(p, x + 39, y + 44, 18, 7, "#75625a", "#544a45", 4, "#64ff8c", True)
        windows(p, x + 41, y + 39, 4, 1, 3, 3, 1, 1, "#7db7d8", "#ffe0a0", 1.0)
        block(p, x + 60, y + 44, 20, 7, "#66686e", "#4b4d53", 4, "#7fe3ff", True)
        windows(p, x + 62, y + 39, 4, 1, 3, 3, 1, 1, "#7db7d8", "#ffe0a0", 1.0)

    def draw_southwest(self, x: int, y: int) -> None:
        p = self.p
        mesa(p, x + 13, y + 14, 17, 11, "#c07a4a")
        mesa(p, x + 33, y + 11, 13, 8, "#b87246")
        mesa(p, x + 62, y + 14, 20, 11, "#c07a4a")
        # Surveyed parcels: stakes, ropes and flags, one of them sold.
        for i, (px, py, w, h, flag) in enumerate(((17, 20, 25, 11, "#ff7a1a"), (46, 19, 32, 12, "#39ff14"), (52, 34, 27, 10, "#ff7a1a"))):
            tint = "#d9bd85" if i != 1 else "#cfae72"
            for yy in range(py, py + h):
                for xx in range(px, px + w):
                    if (xx + yy * 3) % 11 == 0:
                        p.dot(x + xx, y + yy, light(tint, 0.18))
                    elif (yy - py) % 4 == 2 and (xx + yy) % 3:
                        p.dot(x + xx, y + yy, dark(tint, 0.10))
                    else:
                        p.dot(x + xx, y + yy, tint)
            for xx in range(px, px + w):
                if xx % 3 != 0:
                    p.dot(x + xx, y + py, "#f6efd8")
                    p.dot(x + xx, y + py + h - 1, "#f6efd8")
            for yy in range(py, py + h):
                if yy % 3 != 0:
                    p.dot(x + px, y + yy, "#f6efd8")
                    p.dot(x + px + w - 1, y + yy, "#f6efd8")
            for sx, sy in ((px, py), (px + w - 1, py), (px, py + h - 1), (px + w - 1, py + h - 1)):
                p.rect(x + sx, y + sy - 2, 1, 4, "#7a4c30")
            fx, fy = px + w // 2, py + h // 2 + 3
            p.rect(x + fx, y + fy - 9, 1, 9, "#4a4038")
            p.rect(x + fx + 1, y + fy - 9, 5, 4, flag)
            p.rect(x + fx + 1, y + fy - 9, 5, 1, light(flag, 0.4))
            p.dot(x + fx + 5, y + fy - 7, tint)
            p.shade(x + fx + 1, y + fy - 1, 4, 1, 0.25)
            p.claim(x + px - 1, y + py - 3, w + 2, h + 4)
        # The land office.
        block(p, x + 23, y + 44, 21, 7, "#e0c48e", "#a5583a", 6, "#f4e2b4")
        windows(p, x + 26, y + 39, 2, 1, 3, 2, 1, 1, "#4f7f95", "#ffae52", 1.0)
        door(p, x + 35, y + 44, 3, 5, "#6a3f2a")
        cactus(p, x + 18, y + 43, 8)
        cactus(p, x + 48, y + 43, 7)

    def draw_south(self, x: int, y: int) -> None:
        p = self.p
        for tx, tb in ((17, 12), (25, 14), (59, 11), (54, 14)):
            oak(p, x + tx, y + tb, 1)
        # The plaza and County Hall, with the green dome.
        self._paving(x + 14, y + 38, 43, 7, "#cfc7ae")
        block(p, x + 16, y + 41, 38, 13, "#efe9d8", "#c9c2ae", 4, "#ffffff")
        windows(p, x + 19, y + 31, 4, 2, 2, 3, 1, 2, "#5c8294")
        windows(p, x + 41, y + 31, 4, 2, 2, 3, 1, 2, "#5c8294")
        block(p, x + 30, y + 43, 10, 17, "#f7f2e3", "#dcd5c0", 2, "#ffffff")
        for xx in (31, 33, 36, 38):
            p.rect(x + xx, y + 30, 1, 11, "#cbc3aa")
        for i in range(5):
            p.rect(x + 30 + i, y + 25 - i, 10 - i * 2, 1, "#f7f2e3")
        p.oval(x + 35, y + 18.5, 6.6, 6.4, OUTLINE)
        p.oval(x + 35, y + 18.5, 5.6, 5.4, "#4fa382")
        p.oval(x + 33.4, y + 16.8, 2.2, 2.2, "#96d6b8")
        p.rect(x + 28, y + 21, 14, 4, OUTLINE)
        p.rect(x + 29, y + 22, 12, 2, "#efe9d8")
        p.rect(x + 35, y + 6, 1, 7, "#c9c2ae")
        p.rect(x + 36, y + 6, 4, 3, "#ff7a1a")
        p.glow(x + 35, y + 12, "#ffd894", 1.0)
        p.halo(x + 35, y + 18, 10, "#ffd894", 0.28)
        door(p, x + 34, y + 43, 2, 6)
        p.claim(x + 14, y + 5, 44, 40)
        # The substation and the lines that leave it.
        self._paving(x + 60, y + 32, 21, 13, "#8c8f88")
        for i in range(3):
            cx = x + 62 + i * 6
            p.box(cx, y + 36, 5, 6, "#93a584", "#3c4838")
            p.rect(cx + 1, y + 37, 3, 1, "#b3c0a2")
            p.rect(cx + 1, y + 34, 1, 2, "#b8674a")
            p.rect(cx + 3, y + 34, 1, 2, "#b8674a")
            p.glow(cx + 2, y + 39, "#ffb347", 1.0)
        for xx in range(x + 60, x + 81, 2):
            p.rect(xx, y + 43, 1, 2, "#c9ccc4")
        pylon(p, x + 65, y + 31, 17)
        pylon(p, x + 78, y + 25, 17)
        wire(p, x + 65, y + 17, x + 78, y + 11, 1.4)
        wire(p, x + 62, y + 17, x + 75, y + 11, 1.4)

    def draw_southeast(self, x: int, y: int) -> None:
        p = self.p
        # Rows of rented pods on a pier over the bay.
        self._paving(x + 14, y + 9, 40, 36, "#a3a496")
        for yy in range(y + 14, y + 40):
            for xx in range(x + 50, x + 72):
                p.dot(xx, yy, dark("#a3a496", 0.12) if (xx - x) % 6 == 0 or (yy - y) % 5 == 0 else "#a3a496")
        p.rect(x + 50, y + 40, 22, 2, "#5a5f62")
        for xx in range(x + 52, x + 72, 6):
            p.rect(xx, y + 41, 2, 3, "#3f4448")
        p.claim(x + 14, y + 7, 60, 38)
        for row in range(4):
            for col in range(3 if row < 3 else 2):
                cx, base = x + 16 + col * 18, y + 18 + row * 8
                if row == 3:
                    cx += 18
                container(p, cx, base, 16, 7, "#eef1f1" if (row + col) % 3 else "#ffd0e6", "#ff7ab8")
                for i in range(3):
                    p.rect(cx + 4 + i * 4, base - 5, 2, 2, "#4d5a62")
                    p.dot(cx + 4 + i * 4, base - 5, "#7fd8ff")
                    p.glow(cx + 4 + i * 4, base - 5, "#7fe3ff", 1.0)
        block(p, x + 15, y + 45, 17, 7, "#5f7480", "#46565f", 4, "#ff7ab8", True)
        windows(p, x + 17, y + 40, 3, 1, 3, 3, 1, 1, "#9fd0e4", "#ffd890", 1.0)
        # A barge brings the next pods.
        for yy in range(y + 17, y + 39):
            t = (yy - y - 17) / 22.0
            half = 3.6 if t > 0.2 else 1.6 + t * 10
            for xx in range(int(x + 77.5 - half), int(x + 78.5 + half)):
                p.dot(xx, yy, "#27333f" if abs(xx - x - 77.5) >= half - 1 or yy == y + 38 else "#5a6670")
        for i in range(3):
            p.rect(x + 75, y + 21 + i * 5, 5, 4, "#eef1f1" if i % 2 else "#ffd0e6")
            p.rect(x + 75, y + 24 + i * 5, 5, 1, "#a9b1b5")
            p.glow(x + 77, y + 22 + i * 5, "#7fe3ff", 1.0)

    def edge(self) -> None:
        """Darken the rim a little, like a printed map."""
        p = self.p
        for y in range(p.h):
            for x in range(p.w):
                d = min(x, y, p.w - 1 - x, p.h - 1 - y)
                if d < 2:
                    p.shade_dot(x, y, 0.28 if d == 0 else 0.14)

    def paint(self) -> None:
        self.land()
        self.roads()
        for name in sorted(self.cells, key=lambda n: (self.cells[n][1], self.cells[n][0])):
            getattr(self, "draw_" + name)(*self.origin(name))
        self.trees()
        self.edge()


# --- Small moving pieces ------------------------------------------------------

# Each piece: size of a frame, number of frames, and where its row starts.
BITS = {"blades": (17, 17, 4), "steam": (7, 7, 4), "cloud": (15, 9, 4), "flame": (5, 7, 4), "traffic": (6, 6, 16)}


def bits() -> tuple[Image.Image, dict[str, tuple[int, int, int, int]]]:
    width = max(w * n for w, _h, n in BITS.values())
    height = sum(h for _w, h, _n in BITS.values())
    img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    rows = {}
    y = 0
    for kind, (w, h, n) in BITS.items():
        rows[kind] = (y, w, h, n)
        for f in range(n):
            _bit(img, kind, f, f * w, y, w, h)
        y += h
    return img, rows


def _bit(img: Image.Image, kind: str, f: int, ox: int, oy: int, w: int, h: int) -> None:
    def put(x: int, y: int, c: str, a: float = 1.0) -> None:
        if 0 <= x < w and 0 <= y < h:
            img.putpixel((ox + x, oy + y), (*hx(c), int(round(a * 255))))

    if kind == "blades":
        # A third of a turn in four steps.
        for blade in range(3):
            angle = math.radians(blade * 120 + f * 30 - 90)
            for r in range(1, 9):
                put(round(8 + math.cos(angle) * r), round(8 + math.sin(angle) * r), "#ffffff" if r < 6 else "#d5dde2")
        put(8, 8, "#8d979e")
    elif kind == "steam":
        r = (1.5, 2.3, 2.9, 3.4)[f]
        a = (0.80, 0.62, 0.42, 0.20)[f]
        for y in range(h):
            for x in range(w):
                d = math.hypot(x - 3, y - 3)
                if d <= r:
                    put(x, y, "#ffffff" if y < 3 else "#d3dbe0", a)
    elif kind == "cloud":
        a = (0.92, 0.74, 0.50, 0.24)[f]
        for y in range(h):
            for x in range(w):
                lobes = ((4 + f * 0.3, 5, 2.4 + f * 0.4), (8, 3.6, 2.8 + f * 0.3), (11 - f * 0.2, 5.2, 2.0 + f * 0.4))
                if any(math.hypot(x - cx, y - cy) <= r for cx, cy, r in lobes):
                    put(x, y, "#ffffff" if y < 5 else "#cfd8de", a)
    elif kind == "flame":
        lean = (0, 1, 0, -1)[f]
        tall = (6, 5, 6, 4)[f]
        for i in range(tall):
            y = h - 1 - i
            half = 1 if i < tall - 2 else 0
            for x in range(-half, half + 1):
                put(2 + x + (lean if i > 2 else 0), y, "#fff0a0" if i < 2 and x == 0 else ("#ffb03a" if i < 4 else "#ff6a2a"))
    elif kind == "traffic":
        # Four cars and trucks, heading right, down, left and up.
        body = ("#e8573a", "#f2f4f4", "#ffb347", "#4f9fe0")[f % 4]
        long = 5 if f % 2 else 4
        way = f // 4
        for i in range(long):
            at = i if way < 2 else long - 1 - i
            nose = i == long - 1
            if way in (0, 2):
                put(at, 0, "#25303a" if nose else light(body, 0.25))
                put(at, 1, body)
                put(at, 2, "#0b0d11", 0.45)
            else:
                put(0, at, "#25303a" if nose else light(body, 0.25))
                put(1, at, "#25303a" if nose else body)
                put(2, at, "#0b0d11", 0.45)


# --- The corner minimap ---------------------------------------------------------

# One picture a region, 10 x 12 pixels: the landmark you would look for.
ICON_W, ICON_H = 10, 12


def minimap(country: Country) -> Image.Image:
    img = Image.new("RGBA", (country.cols * ICON_W, country.rows * ICON_H), (0, 0, 0, 255))
    for name, (c, r) in country.cells.items():
        for y, row in enumerate(ICONS[name]):
            for x, key in enumerate(row[:ICON_W]):
                ramp = LAND[name][0]
                colour = {".": ramp[2], ",": ramp[1], "'": ramp[3]}.get(key) or INK[key]
                img.putpixel((c * ICON_W + x, r * ICON_H + y), (*hx(colour), 255))
    return img


INK = {
    "#": "#151a22", "w": "#f4f6f4", "g": "#b8c0c4", "s": "#7a858c", "d": "#48525a", "r": "#d2453a", "o": "#ff8a2e",
    "y": "#ffd24a", "b": "#3672a4", "B": "#235584", "c": "#6fc7e8", "p": "#9a6bff", "m": "#ff7ad0", "n": "#39ff14",
    "G": "#2c6141", "t": "#c07a4a", "T": "#8d5333", "k": "#a35c43", "K": "#6f3b2b", "e": "#efe3c4", "a": "#3a3f46",
    "v": "#4fa382",
}

ICONS: dict[str, list[str]] = {
    # Two striped stacks on a dark hall.
    "oldstation": [
        "..........", "..rr..rr..", "..ww..ww..", "..rr..rr..", "..wg..wg..", "..wg..wg..",
        ".########.", ".#ssssss#.", ".#dydydd#.", ".#dddddd#.", ".########.", ",,,,,,,,,,"],
    # The volcano.
    "caldera": [
        "..........", "...oyyo...", "..#oyyo#..", "..#Tyo#K..", ".#TToTKK#.", ".#TToTKK#.",
        "#TTTooKKK#", "#TTTTooKK#", "TTTTTToKKK", "TTTTTTKKKK", "..........", ",,,,,,,,,,"],
    # The dam and its spillways.
    "cascade": [
        "ww......ww", "wsw.bb.wsw", ".sbbccbbs.", "#bbbbbbbb#", "wwwwwwwwww", "ggggwcgggg",
        "ggsgwcgsgg", "sgggcwgggs", "ssggwcggss", "..scwccs..", "...cccc...", "....cc...."],
    # Purple high-rises.
    "neonheights": [
        "....mm....", "...#pp#...", "...#yp#...", ".###pp#...", ".#c#py###.", ".#p#pp#c#.",
        ".#y#yp#p#.", ".#p#pp#y#.", ".#y#py#p#.", ".#p#pp#y#.", ".########.", ",,,,,,,,,,"],
    # Data halls round a garden.
    "northwest": [
        "'.'.'..'..", "..wwwwww..", ".wggggggw.", ".wgGGGGgw.", ".wgGG'Ggw.", ".wggggggw.",
        "..pppppp..", ".########.", ".#wwwwww#.", ".#pppppp#.", ".########.", "'.'..'.'.'"],
    # Glass towers under the peaks.
    "north": [
        "..w....w..", ".wwg..wwg.", ".ssd##ssd.", "ssd#cc#sdd", "..##cb#...", "..#c#b##..",
        "G.#b#c#c#.", "GG#c#b#b#G", "G.#b#c#c#G", "..#c#b#b#.", "..#######.", ",,,,,,,,,,"],
    # Cooling towers.
    "northeast": [
        ".ww....ww.", "..ww.ww...", "..........", ".####.####", ".#wg#.#wg#", ".#wg#.#wg#",
        ".#wg#.#wg#", "#wwgg#wwgg", "#wwgg#wwgg", "#wwgg#wwgg", "##########", ",,,,,,,,,,"],
    # Panels in the sun.
    "sunbasin": [
        ".......yy.", "......yyyy", ".......yy.", "..........", ".wwwwwwww.", ".wbcbbcbw.",
        ".wwwwwwww.", "....s.....", ".wwwwwwww.", ".wbcbbcbw.", ".wwwwwwww.", "....s....."],
    # A domed hall under red cliffs.
    "polytech": [
        "TTT....TTT", "TttT..TttT", "ttttvvtttt", "KKK#vv#KKK", "..#vvvv#..", "###eeee###",
        "#rrreerrr#", "#eeeeeeee#", "#ebebebee#", "#eeee##ee#", "##########", "''''''''''"],
    # The exchange: a pediment on columns.
    "westgate": [
        "..........", "....##....", "...#ee#...", "..#eeee#..", ".#eeeeee#.", "#eeeeeeee#",
        "##nn#nn#n#", "#e#e##e#e#", "#e#e##e#e#", "#e#e##e#e#", "gggggggggg", ",,,,,,,,,,"],
    # The tallest skyline.
    "neoncore": [
        "....nn....", "....##....", "...#nn#...", "...#yv#...", ".###vy#...", ".#c#yv###.",
        ".#y#vy#c#.", ".#c#yv#y#.", ".#y#vv#c#.", ".#c#yv#y#.", "b########b", "bcbbcbbcbb"],
    # A wind turbine on the plain.
    "west": [
        "..w.......", "..ww......", "...w...ww.", "....wwww..", "....dw....", "...ww.....",
        "..w.w.....", ".ww.w.....", "....w.oooo", "....w.o##o", "....w.oooo", "''.'''.'''"],
    # Your headquarters.
    "center": [
        "...n..r...", "...s..s...", "..######..", "..#dddd#..", "..#nnnn#..", ".########.",
        ".#gbgbgb#.", ".#gggggg#.", ".#gbgbgb#.", ".#nn##nn#.", ".########.", "ssssssssss"],
    # A gantry crane and a ship.
    "east": [
        "...o......", "..o#o.....", ".oooooooo.", "..o..o..g.", "..o..o..g.", "..oooo.yyb",
        "..o..o.rrb", ".....#####", "bb.b.#ww#b", "bbbbb###bb", "bcbbbbbbcb", "bbbbcbbbbb"],
    # Round gas holders and the flare.
    "gashub": [
        ".......oo.", ".......yo.", "........s.", "..####..s.", ".#wwwg#.s.", "#wwwwgg#s.",
        "#wwwwgg#s.", "#oooooo#s.", "#wwwggs#s.", ".#gggs#.s.", ".s####s.s.", ",s,,,,s,s,"],
    # The digger on its hill.
    "landfill": [
        "..........", "...###....", "...#c#yyy#", ".s##yyyyy#", ".s.#######", ".d..aaaaaa",
        "..aaaaaaaa", ".'''''''',", "''w'''w'',", "''g'''g'',", "''''''''',", ",,,,,,,,,,"],
    # A locomotive.
    "ironworks": [
        "..........", "..ggg.....", ".gg.......", "..##..###.", "..#d..#c#.", ".########.",
        ".#ooooo#o#", ".#oooooo##", ".########.", ".#s#.#s##.", "gggggggggg", "k,k,k,k,k,"],
    # A brick works with a hot furnace.
    "neonfoundry": [
        ".ss.......", "..ss......", "..#k#.....", "..#k######", "..#kkkkkk#", "..#kckckc#",
        ".##kkkkkk#", ".#kkckckc#", ".#kkkkkkk#", ".#yyk####.", ".#yyk#.,.,", ",,,,,,,,,,"],
    # A parcel for sale.
    "southwest": [
        "..TTTT....", ".TttttT...", ".tttttt.G.", "......#.G.", "......oooG", "......oooo",
        "......#...", "w.w.w.#w.w", "......#...", "w........w", "..........", "w.w.w.w.w."],
    # County Hall.
    "south": [
        "....#o....", "....#oo...", "...#vv#...", "..#vvvv#..", "..#vvvv#..", ".########.",
        "#wwwwwwww#", "#wbwggwbw#", "#wwwggwww#", "#wbwggwbw#", "##########", "eeeeeeeeee"],
    # Rented pods by the water.
    "southeast": [
        "..........", ".#######..", ".#wcwcw#b.", ".#wwwww#bb", ".#######bb", ".#######bc",
        ".#mcmcm#bb", ".#mmmmm#bb", ".#######cb", ".#######bb", ".#wcwcw#bb", ".#######bb"],
}


def data_script(country: Country, rows: dict[str, tuple[int, int, int, int]]) -> str:
    out = ["extends RefCounted", "",
           "# Made by tools/generate_world_map.py together with the pictures in art/map.",
           "# Everything is in art pixels of world_map.png; the map shows one as 2 x 2.", "",
           "const CELL := Vector2(%.1f, %.1f)" % (CW, CH),
           "const ROAD := Vector2(%.1f, %.1f)" % (ROAD_X, ROAD_Y),
           "const PLATE_Y := %.1f" % PLATE_Y,
           "const ICON := Vector2(%.1f, %.1f)" % (ICON_W, ICON_H), "",
           "## Rows of world_map_bits.png: top, width, height and number of frames.",
           "const BITS := {"]
    for kind, (y, w, h, n) in rows.items():
        out.append('    "%s": [%d, %d, %d, %d],' % (kind, y, w, h, n))
    out += ["}", "", "## Where the moving pieces stand: kind, x, y.", "const MOVING := ["]
    for kind, x, y in country.moving:
        out.append('    ["%s", %d, %d],' % (kind, x, y))
    out += ["]", "", "## Open water that catches the sun.", "const GLINTS := ["]
    out += ["    [%d, %d]," % spot for spot in country.glints()]
    out += ["]", "", "## How far each road leaves its straight line, one digit a pixel: pixels south",
            "## for the roads across (by the pixel row of the road), pixels east for the",
            "## roads down (by their column; 3 is on the line).", "const ACROSS := {"]
    for y0 in sorted({y for _x, y, _l in country.road_cells()[0]}):
        out.append('    %d: "%s",' % (y0, "".join(str(bend(x, y0)) for x in range(country.p.w))))
    out += ["}", "const DOWN := {"]
    for x0 in sorted({x for x, _y, _l in country.road_cells()[1]}):
        out.append('    %d: "%s",' % (x0, "".join(str(sway(x0, y) + 3) for y in range(country.p.h))))
    out += ["}", ""]
    return "\n".join(out)


def render() -> dict[str, Image.Image | str]:
    country = Country()
    country.paint()
    p = country.p
    day = Image.new("RGB", (p.w, p.h))
    day.putdata([c for row in p.px for c in row])
    night = Image.new("RGBA", (p.w, p.h), (0, 0, 0, 0))
    for (x, y), (c, a) in p.lit.items():
        night.putpixel((x, y), (*c, int(round(255 * min(1.0, a)))))
    moving, rows = bits()
    out: dict[str, Image.Image | str] = {"world_map": day, "world_map_night": night, "world_map_bits": moving}
    if ICONS:
        out["minimap"] = minimap(country)
    out["data"] = data_script(country, rows)
    return out


def main() -> None:
    made = render()
    if "--preview" in sys.argv:
        folder = Path(sys.argv[sys.argv.index("--preview") + 1])
        for name, picture in made.items():
            if isinstance(picture, Image.Image):
                picture.save(folder / (name + ".png"))
        return
    ART.mkdir(parents=True, exist_ok=True)
    for name, picture in made.items():
        if isinstance(picture, Image.Image):
            picture.save(ART / (name + ".png"))
        else:
            DATA_OUT.write_text(picture)
    print("world map painted")


if __name__ == "__main__":
    main()
