#!/usr/bin/env python3
"""Draw BOLT, the tutorial helper robot, as a full-size pixel-art strip.

Frames (each FRAME_W x FRAME_H, facing right; the game mirrors for left):
  0 idle   1 blink   2 talk A   3 talk B   4 roll A   5 roll B   6 wave

Run from the repository root:  python3 tools/generate_tutorial_bot.py
Writes Godot/art/characters/tutorial_bot.png
"""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_site_props import (  # noqa: E402
    Art, OUTLINE, STEEL, STEEL_D, STEEL_L, STEEL_H, AMBER, AMBER_D, WHITE, CYAN, BLACK,
)

FRAME_W, FRAME_H = 44, 58
OUT = Path(__file__).resolve().parents[1] / "Godot" / "art" / "characters" / "tutorial_bot.png"

SHELL = (226, 232, 236, 255)
SHELL_L = (248, 250, 252, 255)
SHELL_D = (168, 178, 186, 255)
VISOR = (18, 30, 40, 255)
EYE = CYAN
EYE_D = (40, 150, 170, 255)
ACCENT = (57, 220, 117, 255)
ACCENT_D = (30, 150, 76, 255)


def frame(kind: str) -> Art:
    a = Art(FRAME_W, FRAME_H)
    bob = 1 if kind == "roll_b" else 0
    y0 = 2 + bob
    # antenna
    a.vline(21, y0 + 2, 6, OUTLINE)
    a.vline(22, y0 + 2, 6, STEEL_L)
    lit = kind not in ("blink", "roll_b")
    a.rect(19, y0, 6, 5, OUTLINE)
    a.rect(20, y0 + 1, 4, 3, AMBER if lit else AMBER_D)
    a.px(20, y0 + 1, WHITE if lit else AMBER)
    # head
    hx, hy = 7, y0 + 7
    a.rect(hx + 2, hy, 26, 22, OUTLINE)
    a.rect(hx, hy + 2, 30, 18, OUTLINE)
    a.rect(hx + 1, hy + 2, 28, 18, SHELL)
    a.rect(hx + 3, hy + 1, 24, 20, SHELL)
    a.hline(hx + 3, hy + 1, 24, SHELL_L)
    a.vline(hx + 1, hy + 3, 15, SHELL_L)
    a.hline(hx + 3, hy + 20, 24, SHELL_D)
    a.vline(hx + 28, hy + 3, 16, SHELL_D)
    # ear bolts
    a.rect(hx - 2, hy + 8, 3, 6, OUTLINE)
    a.rect(hx + 29, hy + 8, 3, 6, OUTLINE)
    a.vline(hx - 1, hy + 9, 4, STEEL_L)
    a.vline(hx + 30, hy + 9, 4, STEEL)
    # visor
    vx, vy = hx + 4, hy + 5
    a.rect(vx, vy, 22, 12, OUTLINE)
    a.rect(vx + 1, vy + 1, 20, 10, VISOR)
    a.hline(vx + 2, vy + 1, 6, (52, 76, 92, 255))
    if kind == "blink":
        a.hline(vx + 6, vy + 5, 4, EYE)
        a.hline(vx + 13, vy + 5, 4, EYE)
    else:
        for ex in (vx + 6, vx + 13):
            a.rect(ex, vy + 3, 4, 5, EYE)
            a.px(ex, vy + 3, WHITE)
            a.vline(ex + 3, vy + 4, 4, EYE_D)
    if kind == "talk_a":
        a.rect(vx + 9, vy + 8, 5, 2, EYE)
    elif kind == "talk_b":
        a.hline(vx + 8, vy + 9, 7, EYE)
    elif kind == "wave":
        a.hline(vx + 9, vy + 9, 5, EYE)
        a.px(vx + 8, vy + 8, EYE)
        a.px(vx + 14, vy + 8, EYE)
    # neck
    a.rect(18, hy + 21, 8, 3, OUTLINE)
    a.hline(19, hy + 22, 6, STEEL_L)
    # body
    bx, by = 10, hy + 23
    a.rect(bx, by, 24, 16, OUTLINE)
    a.rect(bx + 1, by + 1, 22, 14, SHELL)
    a.hline(bx + 1, by + 1, 22, SHELL_L)
    a.hline(bx + 1, by + 14, 22, SHELL_D)
    a.vline(bx + 22, by + 2, 12, SHELL_D)
    # chest badge: a green circle with a white B
    a.ellipse(bx + 6, by + 2, 12, 12, OUTLINE)
    a.ellipse(bx + 7, by + 3, 10, 10, ACCENT)
    a.ellipse(bx + 8, by + 4, 8, 8, ACCENT)
    a.vline(bx + 10, by + 4, 8, WHITE)
    for yy in (by + 4, by + 7, by + 11):
        a.hline(bx + 10, yy, 3, WHITE)
    a.px(bx + 13, by + 5, WHITE)
    a.px(bx + 13, by + 6, WHITE)
    a.px(bx + 13, by + 9, WHITE)
    a.px(bx + 13, by + 10, WHITE)
    a.vline(bx + 11, by + 3, 1, WHITE)
    a.vline(bx + 11, by + 12, 1, WHITE)
    # arms
    a.rect(bx - 4, by + 2, 5, 10, OUTLINE)
    a.rect(bx - 3, by + 3, 3, 8, STEEL_L)
    a.rect(bx - 4, by + 11, 5, 4, OUTLINE)
    a.rect(bx - 3, by + 12, 3, 2, ACCENT)
    if kind == "wave":
        a.rect(bx + 23, by + 2, 4, 4, OUTLINE)
        a.rect(bx + 26, by - 9, 5, 13, OUTLINE)
        a.rect(bx + 27, by - 8, 3, 11, STEEL_L)
        a.rect(bx + 26, by - 13, 6, 5, OUTLINE)
        a.rect(bx + 27, by - 12, 4, 3, ACCENT)
    else:
        a.rect(bx + 23, by + 2, 5, 10, OUTLINE)
        a.rect(bx + 24, by + 3, 3, 8, STEEL)
        a.rect(bx + 23, by + 11, 5, 4, OUTLINE)
        a.rect(bx + 24, by + 12, 3, 2, ACCENT_D)
    # tread base
    tx, ty = 7, by + 16
    a.rect(tx, ty, 30, 9, OUTLINE)
    a.rect(tx + 1, ty + 1, 28, 7, STEEL_D)
    a.hline(tx + 1, ty + 1, 28, STEEL)
    shift = 1 if kind == "roll_b" else 0
    for x in range(tx + 2 + shift, tx + 28, 3):
        a.vline(x, ty + 2, 5, BLACK)
    for wx in (tx + 3, tx + 13, tx + 23):
        a.rect(wx, ty + 3, 4, 4, OUTLINE)
        a.rect(wx + 1, ty + 4, 2, 2, STEEL_H)
    return a


def main() -> None:
    kinds = ["idle", "blink", "talk_a", "talk_b", "roll_a", "roll_b", "wave"]
    from PIL import Image
    strip = Image.new("RGBA", (FRAME_W * len(kinds), FRAME_H), (0, 0, 0, 0))
    for i, kind in enumerate(kinds):
        img = frame(kind).finish()
        strip.paste(img, (i * FRAME_W, 0), img)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    strip.save(OUT, optimize=True)
    print(f"wrote {len(kinds)} frames to {OUT}")


if __name__ == "__main__":
    main()
