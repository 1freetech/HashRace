#!/usr/bin/env python3
"""Generate the campus power-plant sprites that replace the 64 px atlas cells.

Gas Turbine, Hydro Turbine and Nuclear SMR used to draw from the shared
64 px energy atlas, which reads blurry next to the dedicated modules. These
are drawn in the same 3/4 pixel-art style as battery_storage.png: dark
outline, lit top-left faces, concrete pads.

Run: python3 tools/generate_power_plant_sprites.py [--png preview_dir]
"""
from __future__ import annotations

import importlib.util
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT_DIR = ROOT / "Godot/art/energy"
W, H = 120, 96

spec = importlib.util.spec_from_file_location("sheet", ROOT / "tools/generate_facility_buildings_sheet.py")
sheet = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sheet)
OUTLINE = sheet.OUTLINE
shade = sheet.shade


class Canvas(sheet.Frame):
    def __init__(self, seed: int) -> None:
        self.px = [[None] * W for _ in range(H)]
        self.rng = random.Random(seed)

    def set(self, x, y, c):
        if 0 <= x < W and 0 <= y < H:
            self.px[y][x] = c

    def get(self, x, y):
        if 0 <= x < W and 0 <= y < H:
            return self.px[y][x]
        return None

    def cylinder(self, x: int, y: int, w: int, h: int, base: str, cap: bool = True) -> None:
        """Vertical cylinder with left highlight / right shadow and an elliptic top."""
        for i in range(w):
            t = i / max(1, w - 1)
            if t < 0.18:
                c = shade(base, 1.18)
            elif t < 0.32:
                c = shade(base, 1.06)
            elif t > 0.80:
                c = shade(base, 0.68)
            elif t > 0.62:
                c = shade(base, 0.84)
            else:
                c = base
            self.vline(x + i, y, h, c)
        self.vline(x - 1, y, h, OUTLINE)
        self.vline(x + w, y, h, OUTLINE)
        if cap:
            self.hline(x, y - 1, w, shade(base, 1.25))
            self.hline(x + 1, y - 2, w - 2, OUTLINE)

    def pad(self, x: int, y: int, w: int, h: int) -> None:
        self.rect(x, y, w, h, OUTLINE)
        self.rect(x + 1, y + 1, w - 2, h - 2, "#9a9d94")
        self.hline(x + 1, y + 1, w - 2, "#bfc2b8")
        self.noise(x + 2, y + 3, w - 4, h - 5, "#8a8d84", 0.10)
        self.hline(x + 1, y + h - 2, w - 2, "#6d7169")

    def hazard(self, x: int, y: int, w: int) -> None:
        for i in range(w):
            self.set(x + i, y, "#f2c230" if (i // 3) % 2 == 0 else "#2a2f33")
            self.set(x + i, y + 1, "#f2c230" if ((i + 1) // 3) % 2 == 0 else "#2a2f33")

    def louvres(self, x: int, y: int, w: int, h: int, base: str) -> None:
        self.box(x, y, w, h, shade(base, 0.8))
        for ly in range(y + 2, y + h - 1, 2):
            self.hline(x + 1, ly, w - 2, shade(base, 0.55))
            self.hline(x + 1, ly - 1, w - 2, shade(base, 1.05))

    def bolt(self, x: int, y: int) -> None:
        for dx, dy in [(1, 0), (2, 0), (0, 1), (1, 1), (0, 2), (1, 2), (2, 2), (1, 3), (0, 4)]:
            self.set(x + dx, y + dy, OUTLINE)


def gas_turbine() -> Canvas:
    f = Canvas(1801)
    f.pad(2, 70, 116, 24)
    f.hazard(4, 90, 112)
    # air-intake filter house (left, tall)
    f.box(6, 24, 30, 48, "#8f9aa3")
    f.hline(7, 25, 28, "#c2cbd2")
    f.vline(7, 26, 44, "#b0bac2")
    for row in range(3):
        f.louvres(10, 30 + row * 13, 22, 10, "#a7b2ba")
    f.rect(6, 20, 30, 4, OUTLINE)
    f.rect(7, 21, 28, 2, "#6d7880")
    # turbine enclosure (long acoustic box)
    body = "#d9dee2"
    f.box(34, 42, 58, 30, body)
    f.rect(35, 43, 56, 5, "#eef2f4")
    f.hline(35, 48, 56, shade(body, 0.62))
    for px in range(40, 90, 12):
        f.vline(px, 49, 21, shade(body, 0.72))
        f.door(px + 2, 54, 7, 14, "#b9c1c6")
    f.hline(35, 66, 56, "#2f88c9")
    f.hline(35, 67, 56, "#2f88c9")
    # roof ventilation fans
    for fx in (42, 60, 78):
        f.box(fx, 37, 12, 6, "#a9b3b8")
        f.hline(fx + 1, 38, 10, "#d0d7da")
        f.rect(fx + 4, 39, 4, 2, "#47525a")
    # exhaust stack with red/white bands and heat shimmer
    f.cylinder(96, 8, 12, 64, "#c9ced2")
    for by in (12, 22):
        f.cylinder(96, by, 12, 4, "#d8463c", cap=False)
    f.rect(95, 4, 14, 3, OUTLINE)
    f.rect(96, 5, 12, 1, "#5c6469")
    for i, (hx, hy) in enumerate([(100, 1), (103, 0), (99, 2)]):
        f.set(hx, hy, "#e9d8c4")
    f.rect(92, 52, 4, 6, "#6f7980")  # duct into stack
    # generator / switchgear skid at front-right
    f.box(70, 74, 30, 14, "#59646d")
    f.hline(71, 75, 28, "#86929b")
    f.box(78, 70, 14, 6, "#f2c230")
    f.hline(79, 71, 12, "#ffe07a")
    f.bolt(84, 71)
    for i in range(3):
        f.set(74 + i * 3, 82, "#47d17a" if i else "#e8533f")
    # gas header pipe with valve
    f.rect(10, 78, 58, 3, "#c89a2c")
    f.hline(10, 78, 58, "#e8c25a")
    f.box(28, 75, 6, 9, "#d8463c")
    f.rect(24, 74, 14, 2, "#41484d")
    _outline(f)
    return f


def hydro_turbine() -> Canvas:
    f = Canvas(1802)
    concrete = "#b8b9ae"
    # reservoir behind the dam
    f.rect(0, 6, W, 16, "#2c6f9e")
    for y in range(8, 20, 3):
        for x in range((y * 7) % 11, W, 11):
            f.hline(x, y, 4, "#4a93c4")
            f.set(x + 1, y - 1, "#9fd4f0")
    # dam crest + road
    f.box(0, 20, W, 6, shade(concrete, 1.1))
    f.hline(1, 22, W - 2, "#5f6359")
    for x in range(4, W, 8):
        f.set(x, 22, "#e8e2b0")
    # dam face (sloped look via banding)
    f.rect(0, 26, W, 34, concrete)
    for i, y in enumerate(range(28, 60, 6)):
        f.hline(0, y, W, shade(concrete, 0.84 - i * 0.02))
    f.noise(0, 27, W, 32, shade(concrete, 0.90), 0.08)
    # spillway gates + cascading water down the middle
    for gx in range(44, 76, 10):
        f.box(gx, 18, 8, 6, "#6d7880")
    f.rect(44, 26, 32, 34, "#4b9cd0")
    # falling water: vertical streaks with a staggered phase per column
    for x in range(44, 76):
        phase = f.rng.randint(0, 9)
        lane = "#86c8ee" if x % 3 else "#e9f6ff"
        for y in range(26, 60):
            k = (y + phase) % 10
            if k < 5:
                f.set(x, y, lane)
            elif k == 5 and f.rng.random() < 0.5:
                f.set(x, y, "#ffffff")
    f.noise(44, 26, 32, 3, "#ffffff", 0.5)
    f.vline(43, 26, 34, OUTLINE)
    f.vline(76, 26, 34, OUTLINE)
    # penstocks feeding the powerhouses
    for px in (12, 26, 88, 102):
        f.cylinder(px, 30, 6, 24, "#7d868c", cap=False)
    # powerhouse buildings
    for bx in (4, 80):
        f.box(bx, 52, 36, 22, "#d4d0c2")
        f.rect(bx + 1, 53, 34, 4, "#8e9aa2")
        f.hline(bx + 1, 53, 34, "#b4c0c7")
        f.glass_band(bx + 3, 59, 30, 5, "#7fb4d0")
        f.rollup(bx + 13, 66, 10, 8, "#9aa4aa")
        f.bolt(bx + 4, 66)
    # Tailrace: the outflow runs off the bottom edge so the dam, placed on
    # the shoreline, empties straight into the lake.
    f.rect(36, 60, 48, H - 60, "#2f7fb3")
    f.noise(37, 61, 46, 5, "#e9f6ff", 0.45)
    for y in range(68, H, 3):
        for x in range(38 + (y % 5), 82, 8):
            f.hline(x, y, 4, "#5aa9da")
    f.hline(36, 60, 48, OUTLINE)
    # river walls either side of the channel, then shore boulders
    for side_x, side_w in ((0, 36), (84, 36)):
        f.box(side_x, 74, side_w, 12, "#a9ab9f")
        f.hline(side_x + 1, 75, side_w - 2, "#c9cbbf")
        f.hline(side_x + 1, 84, side_w - 2, "#7b7e74")
        for bx in range(side_x + 2, side_x + side_w - 4, 7):
            by = 86 + (bx * 3) % 4
            f.box(bx, by, 7, H - by, "#8a8d84")
            f.set(bx + 1, by + 1, "#b4b7ad")
            f.set(bx + 2, by + 1, "#b4b7ad")
    f.vline(35, 60, H - 60, OUTLINE)
    f.vline(84, 60, H - 60, OUTLINE)
    # transmission masts and the switchgear stand on the river walls
    for tx in (14, 102):
        for y in range(48, 76):
            f.set(tx, y, "#5a6269")
            f.set(tx + 3, y, "#5a6269")
            if y % 4 == 0:
                f.set(tx + 1, y, "#5a6269")
                f.set(tx + 2, y + 1, "#5a6269")
        f.hline(tx - 3, 48, 10, "#5a6269")
    f.box(22, 76, 12, 8, "#59646d")
    f.box(24, 73, 8, 4, "#f2c230")
    f.bolt(26, 73)
    _outline(f)
    return f


def nuclear_smr() -> Canvas:
    f = Canvas(1803)
    f.pad(2, 66, 116, 28)
    # cooling tower (hyperbolic) with steam plume, back-left
    tower = "#c8ccc4"
    for y in range(14, 70):
        t = (y - 14) / 56.0
        # Hyperbolic shell: narrow waist a quarter of the way down, wide base.
        half = int(round(10 + 7 * ((t - 0.25) / 0.75) ** 2))
        cx = 28
        for x in range(cx - half, cx + half + 1):
            u = (x - (cx - half)) / max(1, 2 * half)
            c = shade(tower, 1.15) if u < 0.22 else shade(tower, 0.72) if u > 0.78 else tower
            f.set(x, y, c)
        f.set(cx - half - 1, y, OUTLINE)
        f.set(cx + half + 1, y, OUTLINE)
        if y % 9 == 0:
            f.hline(cx - half, y, 2 * half + 1, shade(tower, 0.88))
    f.hline(14, 13, 29, OUTLINE)
    f.hline(15, 14, 27, "#6a706a")
    # steam plume: a few soft overlapping puffs drifting right
    for px, py, pr in [(24, 9, 6), (31, 7, 7), (39, 5, 6), (46, 4, 5), (19, 10, 4)]:
        for y in range(py - pr, py + pr + 1):
            for x in range(px - pr, px + pr + 1):
                d = ((x - px) ** 2 + (y - py) ** 2) ** 0.5
                if d <= pr and y < 13:
                    c = "#ffffff" if (x - px) + (y - py) < -pr * 0.4 else "#e6eaec" if d < pr - 1.5 else "#c9d0d4"
                    f.set(x, y, c)
    # containment building: cylinder + dome
    cx, top, r = 74, 20, 18
    f.cylinder(cx - r, top + 10, 2 * r, 34, "#e9ecee", cap=False)
    for dy in range(0, 12):
        half = int((r * r - (12 - dy) ** 2 * (r * r) / 144) ** 0.5) if dy < 12 else r
        for x in range(cx - half, cx + half):
            u = (x - (cx - half)) / max(1, 2 * half)
            c = "#ffffff" if u < 0.3 and dy < 8 else shade("#e9ecee", 0.74) if u > 0.78 else "#e9ecee"
            f.set(x, top + dy, c)
        f.set(cx - half - 1, top + dy, OUTLINE)
        f.set(cx + half, top + dy, OUTLINE)
    f.hline(cx - 4, top - 1, 8, OUTLINE)
    f.hline(cx - r, top + 20, 2 * r, "#2f88c9")
    f.hline(cx - r, top + 21, 2 * r, "#2f88c9")
    # radiation trefoil badge
    f.box(cx - 5, top + 25, 10, 10, "#f2c230")
    for dx, dy in [(0, 0), (-2, -2), (-1, -2), (1, -2), (2, -2), (-3, 2), (-2, 2), (2, 2), (3, 2), (-2, 3), (2, 3)]:
        f.set(cx + dx, top + 30 + dy, OUTLINE)
    # turbine hall (right)
    f.box(92, 36, 24, 32, "#cfd6d9")
    f.roof(93, 37, 22, 6, "#8e9aa2")
    f.glass_band(94, 46, 20, 4, "#7fb4d0")
    f.rollup(99, 56, 10, 12, "#9aa4aa")
    # auxiliary building in front of containment
    f.box(52, 56, 34, 16, "#d4d0c2")
    f.hline(53, 57, 32, "#ecebe2")
    f.door(66, 63, 6, 9, "#5d6a72", glass=True)
    for wx in (56, 76):
        f.window(wx, 61, 5, 4, "#7fb4d0", lit=True)
    # security fence + gate posts
    for x in range(4, 116, 4):
        f.vline(x, 84, 6, "#7a838a")
    f.hline(4, 85, 112, "#a3acb2")
    f.hline(4, 88, 112, "#a3acb2")
    f.hazard(46, 90, 28)
    # backup diesel / switchgear
    f.box(8, 72, 18, 10, "#59646d")
    f.box(11, 69, 12, 4, "#f2c230")
    f.bolt(15, 69)
    _outline(f)
    return f


def _outline(f: Canvas) -> None:
    edge = []
    for y in range(H):
        for x in range(W):
            if f.px[y][x] is not None:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                c = f.get(x + dx, y + dy)
                if c is not None and c != OUTLINE:
                    edge.append((x, y))
                    break
    for x, y in edge:
        f.px[y][x] = OUTLINE


def save(f: Canvas, path: Path, scale: int = 1, bg=None) -> None:
    from PIL import Image
    img = Image.new("RGBA", (W, H), bg or (0, 0, 0, 0))
    for y in range(H):
        for x in range(W):
            c = f.px[y][x]
            if c is not None:
                img.putpixel((x, y), sheet.hx(c[:7]) + (255,))
    if scale != 1:
        img = img.resize((W * scale, H * scale), Image.NEAREST)
    img.save(path)


PLANTS = {"gas_turbine": gas_turbine, "hydro_turbine": hydro_turbine, "nuclear_smr": nuclear_smr}

if __name__ == "__main__":
    preview = Path(sys.argv[sys.argv.index("--png") + 1]) if "--png" in sys.argv else None
    for name, fn in PLANTS.items():
        canvas = fn()
        save(canvas, OUT_DIR / f"{name}.png")
        if preview:
            save(canvas, preview / f"{name}.png", 4, (90, 150, 80, 255))
        print("wrote", OUT_DIR / f"{name}.png")
