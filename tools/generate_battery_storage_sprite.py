#!/usr/bin/env python3
"""Generate Godot/art/energy/battery_storage.png.

The atlas "battery" cell in the energy master sheet is nearly empty (a few
stray pixels), so the starter Battery Storage site rendered as a dashed line.
This draws a battery energy storage system in the same 3/4 pixel-art style as
the facility sheet: two battery enclosures, a PCS/inverter skid and a pad.

Run: python3 tools/generate_battery_storage_sprite.py [--png preview.png]
"""
from __future__ import annotations

import importlib.util
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "Godot/art/energy/battery_storage.png"
W, H = 96, 72

spec = importlib.util.spec_from_file_location("sheet", ROOT / "tools/generate_facility_buildings_sheet.py")
sheet = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sheet)
OUTLINE = sheet.OUTLINE
shade = sheet.shade


class Canvas(sheet.Frame):
    def __init__(self) -> None:
        self.px = [[None] * W for _ in range(H)]
        import random
        self.rng = random.Random(4242)

    def set(self, x, y, c):
        if 0 <= x < W and 0 <= y < H:
            self.px[y][x] = c

    def get(self, x, y):
        if 0 <= x < W and 0 <= y < H:
            return self.px[y][x]
        return None


def enclosure(f: Canvas, x: int, y: int, w: int, roof_h: int, wall_h: int) -> None:
    body = "#e6eaec"
    f.box(x, y, w, roof_h, "#cfd6d9")
    f.hline(x + 1, y + 1, w - 2, "#f4f7f8")
    f.vline(x + 1, y + 1, roof_h - 2, "#e8eef0")
    # roof HVAC units
    for k in range(2):
        hx = x + 4 + k * (w // 2)
        f.box(hx, y + 2, w // 2 - 6, roof_h - 4, "#a9b3b8")
        f.hline(hx + 1, y + 3, w // 2 - 8, "#d0d7da")
        cx = hx + (w // 2 - 6) // 2
        f.rect(cx - 2, y + 4, 4, 2, "#47525a")
    f.box(x, y + roof_h - 1, w, wall_h, body)
    f.hline(x + 1, y + roof_h, w - 2, shade(body, 0.62))
    f.vline(x + 1, y + roof_h + 1, wall_h - 3, "#ffffff")
    # door panels with louvres
    panels = 4
    pw = (w - 4) // panels
    for i in range(panels):
        px = x + 2 + i * pw
        f.vline(px + pw - 1, y + roof_h + 1, wall_h - 3, shade(body, 0.72))
        for ly in range(y + roof_h + 3, y + roof_h + 8, 2):
            f.hline(px + 2, ly, pw - 4, shade(body, 0.80))
        f.set(px + 2, y + roof_h + wall_h - 5, "#47d17a")
    f.hline(x + 1, y + roof_h + wall_h - 3, w - 2, "#3fb6a0")
    f.hline(x + 1, y + roof_h + wall_h - 2, w - 2, shade(body, 0.70))


def render() -> Canvas:
    f = Canvas()
    # concrete pad
    f.rect(2, 52, 92, 18, OUTLINE)
    f.rect(3, 53, 90, 16, "#9a9d94")
    f.hline(3, 53, 90, "#bfc2b8")
    f.noise(4, 55, 88, 13, "#8a8d84", 0.10)
    f.hline(3, 68, 90, "#6d7169")
    # two battery enclosures
    enclosure(f, 6, 18, 40, 10, 30)
    enclosure(f, 50, 18, 40, 10, 30)
    # PCS / inverter skid between and in front
    f.box(36, 44, 24, 16, "#7c8790")
    f.hline(37, 45, 22, "#a9b4bc")
    for xx in range(39, 58, 3):
        f.vline(xx, 47, 10, "#56606a")
    f.box(40, 38, 16, 7, "#f2c230")
    f.hline(41, 39, 14, "#ffe07a")
    for dx, dy in [(0, 0), (1, 0), (-1, 1), (0, 1), (0, 2), (1, 2), (0, 3), (-1, 3)]:
        f.set(48 + dx, 40 + dy, OUTLINE)
    # cable trays to the enclosures
    f.rect(24, 50, 12, 2, "#3a4248")
    f.rect(60, 50, 12, 2, "#3a4248")
    # bollards
    for bx in (4, 90):
        f.rect(bx, 56, 2, 8, "#f0c040")
        f.hline(bx, 59, 2, OUTLINE)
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


if __name__ == "__main__":
    canvas = render()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    save(canvas, OUT)
    if "--png" in sys.argv:
        save(canvas, Path(sys.argv[sys.argv.index("--png") + 1]), 5, (90, 150, 80, 255))
    print("wrote", OUT)
