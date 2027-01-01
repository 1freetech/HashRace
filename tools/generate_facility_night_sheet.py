#!/usr/bin/env python3
"""Paint the HQ City buildings after dark.

Reads the frames of tools/generate_facility_buildings_sheet.py, where the
drawing code marks every window, glass door, sign, neon band and lamp, and
paints only what shines at night: rooms behind the glass, lit signs, neon, and
the light they throw on the wall. Everything else stays transparent, so the
game can lay a frame of this sheet over the same building in daylight colours.

Equipment gets the same treatment from its finished art: fans, status lamps,
signs and orange trim of the mining container, the modular mining hall, the
battery and the solar tracker.

Writes
  Godot/art/buildings/facility_night_sheet.png   3 columns of 160x128 frames:
      the nine facility frames, then the two rival HQ variants
  Godot/art/buildings/c01_mining_container_night.png, modular_mining_hall_night.png
  and Godot/art/energy/battery_storage_night.png, solar_array_overview_night.png,
      each the size of its day art
  Godot/scripts/facility_night_data.gd           which panes can be switched
      off (at night some rooms are dark), neon bands and lamp positions

Run: python3 tools/generate_facility_night_sheet.py [--png preview.png]
"""
from __future__ import annotations

import colorsys
import importlib.util
import random
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SHEET_OUT = ROOT / "Godot/art/buildings/facility_night_sheet.png"
DATA_OUT = ROOT / "Godot/scripts/facility_night_data.gd"

_spec = importlib.util.spec_from_file_location("sheet", ROOT / "tools/generate_facility_buildings_sheet.py")
day = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(day)

FW, FH, COLS = day.FW, day.FH, day.COLS

# Rooms that can be dark at night. The rest (doors, signs, neon) always shine.
SWITCHED = ("office", "racks", "servers", "cleanroom", "bank", "home", "tanks", "skylight")
# The colour each room throws outside, for the soft glow around its glass.
GLOW = {
    "office": "#ffb95e", "racks": "#4dffa0", "servers": "#7f9cff", "cleanroom": "#ffcf3f",
    "bank": "#ffc56b", "home": "#ffae52", "tanks": "#4fd8ff", "skylight": "#8dffc0", "shop": "#ffd894",
}
# Bands the game repaints in the rival's own colour, so they are left out here.
RIVAL_FRAMES = (day.FRAMES.index(day.rival_hq), len(day.FRAMES), len(day.FRAMES) + 1)

Pixel = tuple[int, int, int, int]


def rgba(c: str, a: float = 1.0) -> Pixel:
    r, g, b = day.hx(c[:7])
    return r, g, b, int(round(a * 255))


def mix(a: str, b: str, t: float) -> str:
    x, y = day.hx(a), day.hx(b)
    return "#%02x%02x%02x" % tuple(int(round(p + (q - p) * t)) for p, q in zip(x, y))


class Room:
    """One pane: a small picture of the room behind it, w x h pixels."""

    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.px = [["#000000"] * w for _ in range(h)]

    def set(self, x: int, y: int, c: str) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = c

    def rect(self, x: int, y: int, w: int, h: int, c: str) -> None:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.set(xx, yy, c)

    def bands(self, colours: list[str]) -> None:
        """Light falls off from the ceiling to the floor in flat steps."""
        for y in range(self.h):
            c = colours[min(len(colours) - 1, y * len(colours) // self.h)]
            for x in range(self.w):
                self.px[y][x] = c


WARM = ["#fff0bd", "#ffdc8c", "#fcc468", "#eda650", "#c97e3c"]
COZY = ["#ffe39a", "#ffc964", "#f5a944", "#cf7a30"]
DARK = "#5b3420"


def office(w: int, h: int, rng: random.Random, n: int) -> Room:
    r = Room(w, h)
    r.bands(WARM)
    if h < 6:
        return r
    look = n % 6
    if w >= 8:
        if look == 0:  # someone working late
            r.rect(4, h - 7, 2, 2, DARK)
            r.rect(3, h - 5, 4, 5, DARK)
            r.rect(w - 3, h - 5, 2, 2, "#9fe4ff")
            r.rect(w - 4, h - 3, 4, 1, DARK)
        elif look == 1:  # blinds half down
            for y in range(1, h // 2 + 1, 2):
                r.rect(0, y, w, 1, "#d99b52")
        elif look == 2:  # hanging lamp over a desk
            r.rect(w // 2, 0, 1, 2, DARK)
            r.rect(w // 2 - 1, 2, 3, 1, DARK)
            r.rect(w // 2 - 1, 3, 3, 1, "#fffbe6")
            r.rect(1, h - 3, w - 2, 1, DARK)
            r.rect(2, h - 5, 3, 2, "#9fe4ff")
        elif look == 3:  # shelves
            r.rect(w - 4, 2, 4, h - 2, "#a8683a")
            for y in range(3, h - 1, 3):
                r.rect(w - 4, y + 1, 4, 1, DARK)
                r.set(w - 3, y, "#e2574c")
                r.set(w - 1, y, "#4fa3c7")
        elif look == 4:  # a plant on the sill
            r.rect(1, h - 2, 2, 2, "#8a4a2c")
            r.rect(0, h - 5, 4, 3, "#3f7a3a")
            r.set(1, h - 6, "#5e9c4a")
        else:  # blinds all the way down
            for y in range(1, h, 2):
                r.rect(0, y, w, 1, "#dda55a")
    else:  # a bay of a long glass front: open floor with desks
        if look in (0, 3):
            r.rect(0, h - 3, w, 1, DARK)
            r.rect(1, h - 5, 2, 2, "#9fe4ff")
        elif look == 1:
            r.rect(1, h - 6, 2, 2, DARK)
            r.rect(1, h - 4, 3, 4, DARK)
        elif look == 4:
            for y in range(1, h, 2):
                r.rect(0, y, w, 1, "#e0aa5e")
    return r


def racks(w: int, h: int, rng: random.Random, n: int) -> Room:
    """A hash floor: machines on racks, green status lights in rows."""
    r = Room(w, h)
    r.bands(["#b9ffd6", "#3fae78", "#22785a", "#185a46"])
    if h < 7:
        for x in range(w):
            r.set(x, h - 2, "#12382e")
            if x % 3 != 2:
                r.set(x, h - 2, "#7dffb0" if rng.random() < 0.8 else "#ffb14a")
        return r
    r.rect(0, 2, w, h - 2, "#11302a")
    for y in range(3, h, 2):
        for x in range(w):
            if x == w - 1:
                r.set(x, y, "#1f6a50")
            elif rng.random() < 0.74:
                r.set(x, y, "#6dffa8" if rng.random() < 0.86 else "#ffb14a")
            else:
                r.set(x, y, "#247a58")
    return r


def servers(w: int, h: int, rng: random.Random, n: int) -> Room:
    """An AI hall: tall cabinets either side of a bright aisle."""
    r = Room(w, h)
    tone = [("#dfe9ff", "#7da2ff", "#4766d8", "#2c3f94"), ("#eee0ff", "#b08cff", "#7a55dd", "#4a3399")][(n // 12) % 2]
    r.bands([tone[0], tone[1], tone[1], tone[2], tone[2], tone[3]])
    cab = mix(tone[3], "#0c1024", 0.62)
    r.rect(0, 2, 3, h - 2, cab)
    r.rect(w - 2, 2, 2, h - 2, cab)
    for y in range(3, h - 1, 2):
        r.set(1, y, "#9fe9ff" if rng.random() < 0.7 else "#ff9ae0")
        if rng.random() < 0.7:
            r.set(2, y, "#5cc8ff")
        r.set(w - 1, y, "#9fe9ff" if rng.random() < 0.6 else tone[2])
    return r


def cleanroom(w: int, h: int, rng: random.Random, n: int) -> Room:
    """Chip fabs keep yellow light where the wafers are printed."""
    r = Room(w, h)
    r.bands(["#fff3a6", "#ffd84a", "#f3b52c", "#c98a1c"])
    if n % 3 == 0:
        r.rect(2, h - 3, 2, 3, "#fdfbe8")  # a suited engineer
    elif n % 3 == 1:
        r.rect(w - 5, h - 2, 4, 2, "#7a5a1c")
    return r


def bank(w: int, h: int, rng: random.Random, n: int) -> Room:
    r = Room(w, h)
    r.bands(["#fff0c4", "#ffd98a", "#f7bb5e", "#d79043"])
    for y in range(3, h, 4):
        r.rect(0, y, w, 1, "#a86a34")
    return r


def home(w: int, h: int, rng: random.Random, n: int) -> Room:
    """The land office is a cottage: curtains and a window cross."""
    r = Room(w, h)
    r.bands(COZY)
    r.rect(w // 2, 0, 1, h, "#7a4a2a")
    r.rect(0, h // 2 - 1, w, 1, "#7a4a2a")
    for y in range(h):
        c = "#d9604a" if y < h - 3 else "#b84a3a"
        r.rect(0, y, 2 if y < h // 2 else 1, 1, c)
        r.rect(w - (2 if y < h // 2 else 1), y, 2, 1, c)
    return r


def tanks(w: int, h: int, rng: random.Random, n: int) -> Room:
    """Immersion tanks: blue light from the fluid, bubbles rising."""
    r = Room(w, h)
    r.bands(["#c9f6ff", "#6fdcff", "#2fa9dc", "#1b6fa8"])
    for x in range(1, w, 3):
        r.set(x, 1 + rng.randrange(max(1, h - 2)), "#f2feff")
    r.rect(0, h - 1, w, 1, "#123f66")
    return r


def skylight(w: int, h: int, rng: random.Random, n: int) -> Room:
    r = Room(w, h)
    r.bands(["#e4ffee", "#9dffc8", "#5fe0a0", "#37a877"])
    for x in range(5, w, 6):
        r.rect(x, 0, 1, h, "#2b7a5c")
    return r


def shop(w: int, h: int, rng: random.Random, n: int) -> Room:
    r = Room(w, h)
    r.bands(["#fffbe2", "#fff0b8", "#ffe09a", "#fbcb7c", "#e0a65c"])
    for x in range(4, w, 9):
        r.rect(x, 0, 3, 1, "#ffffff")
    return r


def door(w: int, h: int, rng: random.Random, n: int) -> Room:
    r = Room(w, h)
    r.bands(["#fff6d6", "#ffe6a6", "#ffd482", "#f8bd66", "#e39f50"])
    r.rect(w // 2, 0, 1, h, "#9a6234")
    return r


ROOMS = {"office": office, "racks": racks, "servers": servers, "cleanroom": cleanroom, "bank": bank,
         "home": home, "tanks": tanks, "skylight": skylight, "shop": shop, "door": door}


def paint(index: int, f) -> tuple[list[list[Pixel | None]], list, list, list]:
    """The lit pixels of one frame, plus its switchable panes, neon and lamps."""
    out: list[list[Pixel | None]] = [[None] * FW for _ in range(FH)]
    rng = random.Random(7000 + index)
    owned: dict[int, list[tuple[int, int]]] = {}
    for y in range(FH):
        for x in range(FW):
            if f.owner[y][x] is not None:
                owned.setdefault(f.owner[y][x], []).append((x, y))
    switched, neon = [], []
    rival = index in RIVAL_FRAMES

    # 1. Light on the wall: warm around the entrance, coloured beside neon.
    def wash(x: int, y: int, c: str, a: float) -> None:
        if 0 <= x < FW and 0 <= y < FH and f.px[y][x] not in (None, day.OUTLINE) and f.owner[y][x] is None:
            if len(f.px[y][x]) == 7 and (out[y][x] is None or out[y][x][3] < int(a * 255)):
                out[y][x] = rgba(c, a)

    for kind, x, y, w, h, c in f.panes:
        if kind in ("door", "porch"):
            cx, cy = x + w / 2.0, y + 2.0
            for yy in range(y - 12, day.GROUND + 1):
                for xx in range(int(cx) - 30, int(cx) + 31):
                    d = ((xx + 0.5 - cx) / 30.0) ** 2 + ((yy + 0.5 - cy) / (12.0 if yy < cy else 22.0)) ** 2
                    a = 0.40 if d < 0.22 else (0.26 if d < 0.52 else (0.13 if d < 1.0 else 0.0))
                    if a > 0.0:
                        wash(xx, yy, "#ffc277", a)
        elif kind == "neon" and not rival:
            for step, a in ((1, 0.42), (2, 0.24), (3, 0.12)):
                for xx in range(x, x + w):
                    wash(xx, y - step, c, a)
                    wash(xx, y + h - 1 + step, c, a)

    # 2. The panes themselves.
    for i, (kind, x, y, w, h, c) in enumerate(f.panes):
        pixels = owned.get(i, [])
        if not pixels:
            continue
        if kind in ROOMS:
            room = ROOMS[kind](w, h, rng, i)
            for px, py in pixels:
                out[py][px] = rgba(room.px[py - y][px - x])
            if kind in SWITCHED:
                x0, y0 = min(p[0] for p in pixels), min(p[1] for p in pixels)
                x1, y1 = max(p[0] for p in pixels) + 1, max(p[1] for p in pixels) + 1
                switched.append((kind, x0, y0, x1 - x0, y1 - y0))
        elif kind == "neon":
            if not rival:
                for px, py in pixels:
                    out[py][px] = rgba(mix(c, "#ffffff", 0.45 if py == y and h > 1 else 0.12))
                neon.append((x, y, w, h, c))
        elif kind == "sign":
            for px, py in pixels:
                text = f.px[py][px] == c
                out[py][px] = rgba(mix(c, "#ffffff", 0.25)) if text else rgba(mix("#0a0f12", c, 0.16))
        elif kind == "lightbox":
            for px, py in pixels:
                if f.px[py][px] == "#2b2118":
                    out[py][px] = rgba("#3a1c06")
                else:
                    t = 0.45 - 0.30 * abs((py - y) - (h - 1) / 2.0) / ((h - 1) / 2.0)
                    out[py][px] = rgba(mix(c, "#fff3c0", t))
        elif kind == "leds":
            for px, py in pixels:
                out[py][px] = rgba("#8dffb4" if (px + py) % 4 else "#eafff1")
        elif kind == "seam":  # light under a roller door
            for px, py in pixels:
                out[py][px] = rgba("#ffcf86", 0.9)
        elif kind == "vent":
            for px, py in pixels:
                out[py][px] = rgba(["#ff9a4a", "#d9702f", "#8c421f"][min(2, (py - y) // 2)], 0.75)
        elif kind == "fan":  # the hash floor glows through the fan wall
            for px, py in pixels:
                d = max(abs(px - x - w / 2.0 + 0.5), abs(py - y - h / 2.0 + 0.5))
                out[py][px] = rgba("#4dffa0" if d < 2 else ("#2bb377" if d < 4 else "#17644a"))
        elif kind == "uplight":  # floor lamps between the bank's columns
            for px, py in pixels:
                t = (py - y) / float(h - 1)
                a = 0.24 + 0.60 * (int(t * 6.0) / 6.0) ** 1.4
                out[py][px] = rgba("#ffdf9e" if px - x < 3 else "#dd9c4c", a)
        elif kind == "pediment":  # lit from the ledge below it
            for px, py in pixels:
                out[py][px] = rgba("#ffd88f", max(0.12, 0.62 - 0.12 * ((51 - y) // 3)))
        elif kind == "porch":  # a wooden door under a lamp
            for px, py in pixels:
                out[py][px] = rgba("#ffb566", 0.42 if py - y < h // 2 else 0.24)
        else:
            raise SystemExit("no night art for " + kind)

    # 3. Small lamps on masts, stacks and cabinets.
    lamps = []
    for x, y, c in f.beacons:
        out[y][x] = rgba(mix(c, "#ffffff", 0.35))
        out[y][x + 1] = rgba(mix(c, "#ffffff", 0.35))
        lamps.append((x + 1, y, c))

    for kind, x, y, w, h in switched:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                i = f.owner[yy][xx]
                assert i is None or f.panes[i][0] == kind, "frame %d: a %s pane covers a %s" % (index, kind, f.panes[i][0])
    return out, switched, neon, lamps


# ---------------------------------------------------------------------------
# Equipment: light picked out of the finished art by colour.
# ---------------------------------------------------------------------------

def container_light(x: int, y: int, r: int, g: int, b: int) -> Pixel | None:
    if 11 <= x <= 34 and 22 <= y <= 81:  # the three fans, lit from inside
        cy = 32 + 20 * min(2, (y - 22) // 20)
        d = ((x + 0.5 - 23) ** 2 + (y + 0.5 - cy) ** 2) ** 0.5
        if b > g + 30:  # blue housing
            return rgba("#2fd0ff" if d < 9.5 else "#1689c8")
        if d < 7.5:
            return rgba("#c9ffe4") if max(r, g, b) > 150 else rgba("#1f9c74" if max(r, g, b) > 70 else "#0c3a34")
        return None
    if r > 200 and 120 < g < 215 and b < 110:  # warning sign and status lamp
        return rgba("#ffd34d")
    if 55 <= x <= 68 and 30 <= y <= 35 and r > 85:  # cabinet display
        return rgba("#7dffb0")
    return None


def battery_light(x: int, y: int, r: int, g: int, b: int) -> Pixel | None:
    if g > 180 and r < 120 and b < 170:
        return rgba("#8dffb4")
    if g > 140 and r < 110 and b > 120:
        return rgba("#4dffd2")
    if r > 220 and g > 160 and b < 130:
        return rgba("#ffd95e")
    return None


def solar_light(x: int, y: int, r: int, g: int, b: int) -> Pixel | None:
    if r > 150 and r > g + 25 and g > 60 and b < 120 and 30 <= y < 107:
        if y < 44:  # the lamp on the mast
            return rgba(mix("#ff9a2e", "#fff0c0", (r - 150) / 105.0))
        return rgba(mix("#ff8a24", "#ffe07a", (r - 150) / 105.0))
    return None


def hall_light(x: int, y: int, r: int, g: int, b: int) -> Pixel | None:
    h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
    if 0.02 < h < 0.13 and s > 0.70 and v > 0.62:  # orange trim, lamps, signs
        return rgba(mix("#ff7a1a", "#ffd9a0", max(0.0, min(1.0, (v - 0.75) * 1.6 + (1.0 - s) * 1.5))), min(1.0, 0.45 + (v - 0.62) * 2.2))
    if s < 0.12 and v > 0.86:  # white lettering
        return rgba("#fff4e2", 0.9)
    return None


CAMPUS = [
    ("art/buildings/c01_mining_container", container_light),
    ("art/energy/battery_storage", battery_light),
    ("art/energy/solar_array_overview", solar_light),
    ("art/buildings/modular_mining_hall", hall_light),
]


def campus_night(name: str, light) -> Image.Image:
    base = ROOT / "Godot" / (name + ("_atlas.png" if name.endswith("hall") else ".png"))
    src = Image.open(base).convert("RGBA")
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    for y in range(src.height):
        for x in range(src.width):
            r, g, b, a = src.getpixel((x, y))
            c = light(x, y, r, g, b) if a > 200 else None
            if c is not None:
                out.putpixel((x, y), c)
    return out


def render():
    frames = day.render() + day.render(day.RIVAL_VARIANTS)
    return frames, [paint(i, f) for i, f in enumerate(frames)]


def to_image(painted) -> Image.Image:
    rows = (len(painted) + COLS - 1) // COLS
    img = Image.new("RGBA", (FW * COLS, FH * rows), (0, 0, 0, 0))
    for i, (out, _s, _n, _l) in enumerate(painted):
        ox, oy = (i % COLS) * FW, (i // COLS) * FH
        for y in range(FH):
            for x in range(FW):
                if out[y][x] is not None:
                    img.putpixel((ox + x, oy + y), out[y][x])
    return img


def to_gdscript(painted) -> str:
    lines = [
        "extends RefCounted",
        "",
        "# Generated by tools/generate_facility_night_sheet.py. Edit the generator, not",
        "# this file. All positions are pixels inside a 160x128 building frame; frames",
        "# 0-8 are the facility sheet, 9 and 10 the rival HQ variants 1 and 2.",
        "",
        "## The colour each kind of room throws outside.",
        "const GLOW := {",
    ]
    lines += ['    "%s": Color("%s"),' % (k, v[1:]) for k, v in GLOW.items()]
    lines += ["}", "", "## Rooms that can be dark: [kind, rect] per frame.", "const PANES := ["]
    for _o, switched, _n, _l in painted:
        lines.append("    [")
        lines += ['        ["%s", Rect2i(%d, %d, %d, %d)],' % s for s in switched]
        lines.append("    ],")
    lines += ["]", "", "## Neon bands in the building's own colour: [rect, colour] per frame.", "const NEON := ["]
    for _o, _s, neon, _l in painted:
        lines.append("    [%s]," % ", ".join('[Rect2(%d, %d, %d, %d), Color("%s")]' % (x, y, w, h, c[1:]) for x, y, w, h, c in neon))
    lines += ["]", "", "## Small lamps: [position, colour] per frame.", "const LAMPS := ["]
    for _o, _s, _n, lamps in painted:
        lines.append("    [%s]," % ", ".join('[Vector2(%d, %d), Color("%s")]' % (x, y, c[1:]) for x, y, c in lamps))
    lines += ["]", ""]
    return "\n".join(lines)


def preview(frames, painted, path: str, scale: int = 3) -> None:
    """Both sheets as the game shows them at 23:00."""
    tint = (0.46, 0.52, 0.74)
    lit = to_image(painted)
    img = Image.new("RGB", lit.size, (30, 62, 44))
    for i, f in enumerate(frames):
        ox, oy = (i % COLS) * FW, (i // COLS) * FH
        for y in range(FH):
            for x in range(FW):
                c = f.px[y][x]
                if c is not None and len(c) == 7:
                    img.putpixel((ox + x, oy + y), tuple(int(v * t) for v, t in zip(day.hx(c), tint)))
    img.paste(lit, (0, 0), lit)
    img.resize((img.width * scale, img.height * scale), Image.NEAREST).save(path)


if __name__ == "__main__":
    day_frames, night = render()
    to_image(night).save(SHEET_OUT, optimize=True)
    DATA_OUT.write_text(to_gdscript(night))
    for campus_name, campus_light in CAMPUS:
        campus_night(campus_name, campus_light).save(ROOT / "Godot" / (campus_name + "_night.png"), optimize=True)
    if "--png" in sys.argv:
        preview(day_frames, night, sys.argv[sys.argv.index("--png") + 1])
    print("wrote", SHEET_OUT)
