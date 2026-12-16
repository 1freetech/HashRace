#!/usr/bin/env python3
"""Draw BOLT, the tutorial helper, as a full-size humanoid robot strip.

BOLT is a slim service humanoid about the operator's height: a pearl-white
shell over a carbon-black frame, a glass face visor with LED eyes, a sensor
puck on the crown, exposed actuator discs at the shoulders, elbows, hips and
knees, articulated hands and flat walking feet. Neon green status lights and
neon orange seam lines match the game's UI.

Frames (each FRAME_W x FRAME_H, front three-quarter, travelling right; the
game mirrors for left):
  0 idle   1 blink   2 talk A   3 talk B   4 walk A (right foot up)
  5 walk pass   6 wave   7 walk C (left foot up)

Run from the repository root:  python3 tools/generate_tutorial_bot.py
Writes Godot/art/characters/tutorial_bot.png
"""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_site_props import Art, OUTLINE, WHITE  # noqa: E402

FRAME_W, FRAME_H = 48, 80
OUT = Path(__file__).resolve().parents[1] / "Godot" / "art" / "characters" / "tutorial_bot.png"

SHELL = (230, 235, 239, 255)
SHELL_L = (250, 252, 253, 255)
SHELL_D = (182, 192, 200, 255)
SHELL_DD = (140, 151, 161, 255)
CARBON = (40, 45, 53, 255)
CARBON_L = (70, 77, 88, 255)
CARBON_D = (22, 25, 30, 255)
JOINT = (98, 107, 120, 255)
JOINT_L = (156, 166, 178, 255)
VISOR = (9, 13, 19, 255)
VISOR_GLINT = (66, 92, 116, 255)
VISOR_EDGE = (30, 40, 52, 255)
GREEN = (57, 255, 20, 255)
GREEN_D = (24, 150, 20, 255)
ORANGE = (255, 122, 26, 255)
ORANGE_D = (186, 80, 14, 255)


def joint(a: Art, cx: int, cy: int, r: int = 2) -> None:
    """Exposed rotary actuator: dark ring, metal disc, lit edge, dark hub."""
    if r >= 2:
        a.rect(cx - 2, cy - 3, 5, 7, CARBON_D)
        a.rect(cx - 3, cy - 2, 7, 5, CARBON_D)
        a.rect(cx - 1, cy - 2, 3, 5, JOINT)
        a.rect(cx - 2, cy - 1, 5, 3, JOINT)
        a.hline(cx - 1, cy - 2, 2, JOINT_L)
        a.px(cx - 2, cy - 1, JOINT_L)
    else:
        a.rect(cx - 2, cy - 2, 5, 5, CARBON_D)
        a.rect(cx - 1, cy - 1, 3, 3, JOINT)
        a.px(cx - 1, cy - 1, JOINT_L)
    a.px(cx, cy, CARBON_D)


def shell(a: Art, x: int, y: int, w: int, h: int) -> None:
    """A white body panel lit from the upper left."""
    a.rect(x, y, w, h, SHELL)
    a.hline(x, y, w, SHELL_L)
    a.vline(x, y, h, SHELL_L)
    a.vline(x + w - 1, y + 1, h - 1, SHELL_D)
    a.hline(x + 1, y + h - 1, w - 1, SHELL_D)


def head(a: Art, y: int, kind: str, look: int) -> None:
    # sensor puck on the crown
    a.rect(22, y, 4, 2, CARBON)
    a.hline(22, y, 4, CARBON_L)
    a.px(23 + (1 if kind != "blink" else 0), y + 1, GREEN)
    hy = y + 2
    # helmet: a smooth oval shell, lit from the upper left
    a.ellipse(17, hy, 14, 16, SHELL)
    a.ellipse(18, hy + 1, 9, 6, SHELL_L)
    a.vline(29, hy + 4, 8, SHELL_D)
    a.vline(30, hy + 6, 4, SHELL_DD)
    # seam where the face plate meets the skull
    a.hline(19, hy + 4, 10, SHELL_D)
    # glass face visor with a curved lower edge
    vx, vy = 18, hy + 5
    a.rect(vx, vy, 12, 7, VISOR)
    a.hline(vx + 1, vy + 7, 10, VISOR)
    a.hline(vx + 2, vy + 8, 8, VISOR_EDGE)
    a.hline(vx + 1, vy + 1, 3, VISOR_GLINT)
    a.px(vx + 1, vy + 2, VISOR_GLINT)
    # LED bar eyes glance toward travel
    ex = vx + 2 + look
    if kind == "blink":
        a.hline(ex, vy + 3, 3, GREEN_D)
        a.hline(ex + 5, vy + 3, 3, GREEN_D)
    else:
        for x in (ex, ex + 5):
            a.hline(x, vy + 2, 3, GREEN)
            a.hline(x, vy + 3, 3, GREEN)
            a.px(x, vy + 2, WHITE)
            a.hline(x, vy + 4, 3, GREEN_D)
    # voice equaliser in the lower visor
    mx = vx + 4 + look
    if kind in ("talk_a", "talk_b"):
        heights = (1, 2, 1, 2) if kind == "talk_a" else (2, 1, 2, 1)
        for i, hgt in enumerate(heights):
            a.vline(mx + i, vy + 7 - hgt, hgt, GREEN if hgt == 2 else GREEN_D)
    elif kind == "wave":
        a.hline(mx, vy + 7, 4, GREEN_D)
        a.px(mx - 1, vy + 6, GREEN_D)
        a.px(mx + 4, vy + 6, GREEN_D)
    # jaw and neck actuator stack
    a.rect(20, hy + 15, 8, 2, SHELL_D)
    a.rect(21, hy + 17, 6, 3, CARBON)
    a.vline(22, hy + 17, 3, CARBON_L)
    a.vline(25, hy + 17, 3, CARBON_D)


def torso(a: Art, y: int) -> None:
    # V-shaped chest plate tapering to a narrow waist
    rows = []
    for i in range(14):
        inset = 0 if i < 6 else (i - 5) // 2 + 1
        rows.append((16 + inset, 16 - 2 * inset))
    for i, (x, w) in enumerate(rows):
        a.hline(x, y + i, w, SHELL)
        a.px(x + w - 1, y + i, SHELL_D)
        a.px(x, y + i, SHELL_L)
    a.hline(17, y, 14, SHELL_L)
    # pectoral panel seams and sternum
    for k in range(5):
        a.px(17 + k, y + 7 + k // 2, SHELL_D)
        a.px(30 - k, y + 7 + k // 2, SHELL_D)
    a.vline(24, y + 8, 5, SHELL_D)
    a.vline(23, y + 9, 3, SHELL_L)
    # chest status bar
    a.rect(20, y + 3, 8, 3, CARBON_D)
    a.hline(21, y + 4, 6, GREEN)
    a.px(21, y + 4, WHITE)
    # orange collar seam
    a.hline(19, y + 1, 10, ORANGE)
    # carbon abdomen: segmented actuator bands
    ay = y + 14
    a.rect(20, ay, 8, 5, CARBON)
    for k in range(2):
        a.hline(20, ay + 1 + 2 * k, 8, CARBON_L)
    a.vline(24, ay, 5, CARBON_D)
    # pelvis block with hip plates
    py = ay + 5
    a.rect(17, py, 14, 5, CARBON)
    a.hline(17, py, 14, CARBON_L)
    shell(a, 17, py + 1, 4, 4)
    shell(a, 27, py + 1, 4, 4)
    a.rect(22, py + 1, 4, 3, CARBON_D)
    a.hline(23, py + 2, 2, GREEN_D)


def shoulder(a: Art, side: int, y: int) -> int:
    sx = 11 if side < 0 else 32
    a.ellipse(sx, y - 1, 6, 6, SHELL)
    a.hline(sx + 1, y - 1, 4, SHELL_L)
    a.px(sx + (5 if side < 0 else 0), y + 3, SHELL_D)
    a.hline(sx + 1, y + 4, 4, SHELL_D)
    return sx + 1


def arm(a: Art, side: int, y: int, swing: int) -> None:
    """side -1 = image left, +1 = image right. swing > 0 brings the hand forward."""
    ux = shoulder(a, side, y)
    # upper arm, a hair clear of the chest
    shell(a, ux, y + 5, 4, 8)
    joint(a, ux + 1, y + 14, 1)
    # forearm: a forward swing lifts and tucks it, a back swing drops it
    fx = ux + (0 if swing == 0 else (1 if (swing > 0) == (side < 0) else -1)) * (1 if swing > 0 else 0)
    fy = y + 16 - (1 if swing > 0 else 0) + (1 if swing < 0 else 0)
    shell(a, fx, fy, 4, 8)
    a.vline(fx + (3 if side < 0 else 0), fy + 2, 4, ORANGE)
    # articulated hand: palm and three fingers
    hy = fy + 8
    a.rect(fx, hy, 4, 3, CARBON)
    a.hline(fx, hy, 4, CARBON_L)
    for k in (0, 2):
        a.vline(fx + k + (1 if side > 0 else 0), hy + 3, 2, CARBON_D)
    a.vline(fx + (3 if side < 0 else 0), hy + 1, 3, CARBON_D)


def wave_arm(a: Art, y: int) -> None:
    ux = shoulder(a, 1, y)
    # upper arm out to the side
    shell(a, ux + 3, y + 1, 7, 4)
    joint(a, ux + 11, y + 3, 1)
    # forearm raised
    shell(a, ux + 10, y - 8, 4, 9)
    a.vline(ux + 10, y - 6, 4, ORANGE)
    # open hand, fingers spread
    hy = y - 12
    a.rect(ux + 10, hy, 4, 4, CARBON)
    a.hline(ux + 10, hy + 3, 4, CARBON_L)
    for k in (0, 2, 4):
        a.vline(ux + 9 + k, hy - 2, 2, CARBON_D)
    a.px(ux + 8, hy + 1, CARBON_D)


def leg(a: Art, side: int, y: int, lift: int) -> None:
    lx = 17 if side < 0 else 25
    # thigh
    shell(a, lx, y, 6, 12)
    a.vline(lx + (1 if side < 0 else 4), y + 3, 7, ORANGE)
    # knee actuator rises as the leg lifts
    ky = y + 13 - lift // 2
    joint(a, lx + 3, ky, 2)
    # shin: carbon frame with a white guard
    sy = ky + 3
    sh = 10 - (lift - lift // 2)
    a.rect(lx, sy, 6, sh, CARBON)
    shell(a, lx + 1, sy, 4, max(2, sh - 3))
    a.vline(lx + 5, sy, sh, CARBON_D)
    # ankle and flat foot
    fy = sy + sh
    a.rect(lx + 1, fy, 4, 1, JOINT)
    a.rect(lx - 1, fy + 1, 8, 3 if lift == 0 else 2, CARBON)
    a.hline(lx - 1, fy + 1, 8, CARBON_L)
    if lift == 0:
        a.hline(lx - 1, fy + 3, 8, CARBON_D)
    a.px(lx + (6 if side > 0 else 0), fy + 2, GREEN_D)


def frame(kind: str) -> Art:
    a = Art(FRAME_W, FRAME_H)
    walking = kind.startswith("walk")
    bob = 1 if kind == "walk_pass" else 0
    top = 3 + bob
    lift_l = 4 if kind == "walk_c" else 0
    lift_r = 4 if kind == "walk_a" else 0
    look = 1 if walking else 0
    chest_y = top + 22
    leg_y = chest_y + 22
    # far-side limbs first so the near ones overlap
    leg(a, 1, leg_y, lift_r)
    leg(a, -1, leg_y, lift_l)
    torso(a, chest_y)
    swing = {"walk_a": 1, "walk_c": -1}.get(kind, 0)
    arm(a, -1, chest_y + 1, swing)
    if kind == "wave":
        wave_arm(a, chest_y + 1)
    else:
        arm(a, 1, chest_y + 1, -swing)
    head(a, top, kind, look)
    return a


KINDS = ["idle", "blink", "talk_a", "talk_b", "walk_a", "walk_pass", "wave", "walk_c"]


def main() -> None:
    from PIL import Image
    strip = Image.new("RGBA", (FRAME_W * len(KINDS), FRAME_H), (0, 0, 0, 0))
    for i, kind in enumerate(KINDS):
        img = frame(kind).finish()
        strip.paste(img, (i * FRAME_W, 0), img)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    strip.save(OUT, optimize=True)
    if "--preview" in sys.argv:
        out = sys.argv[sys.argv.index("--preview") + 1]
        bg = Image.new("RGBA", strip.size, (78, 128, 72, 255))
        bg.alpha_composite(strip)
        bg.resize((strip.width * 6, strip.height * 6), Image.NEAREST).save(out)
    print(f"wrote {len(KINDS)} frames to {OUT}")


if __name__ == "__main__":
    main()
