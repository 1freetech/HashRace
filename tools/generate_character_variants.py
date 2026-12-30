#!/usr/bin/env python3
"""Generate the Hash Race character build assets from the approved player sheet.

Every character in the live game (the player, named rivals, campus staff, the
utility field operator and every street representative) uses one chibi build:
the approved 32-pose player sheet (art/characters/default_player_sheet.png).
This tool splits the 24 runtime frames (idle, 4 walk poses and the riding
pose x 4 facings) into parts (the side walk and the ride pose are rigged from
the standing side pose: see SIDE_RIG and side_ride_frame),
reshapes the hair/headwear inside each frame, cleans the result, and writes:

  art/characters/character_base_compact.png   960x960
      The approved frames relocated into a compact 6x4 grid of 160x240 cells
      (feet at 80,232), with the soft brown alpha fringe turned into a crisp
      outline so recoloured characters never carry a halo.

  art/characters/character_style_masks.png    960 x 960*STYLES
      One compact mask per hair style, stacked vertically. Per pixel:
      R = part class * 16, G = shade (0-255), A = alpha.
      Classes: 0 removed, 1 keep base colour, 2 skin, 3 hair, 4 suit accent,
      5 armour, 6 scouter lens, 7 outline, 8 hat.

  art/characters/npc_cast_atlas.png
      The supporting cast pre-coloured at the on-screen size (60x90 cells:
      at the default 0.75 camera zoom one texel is one screen pixel), using a
      premultiplied Lanczos downscale and a hard alpha edge. One 360x360 block
      per person, CAST_COLUMNS blocks per row.

  scripts/character_palettes.gd
      Generated ramps, style names and the cast list shared with the runtime
      builder (scripts/character_variants.gd).

Run: python3 tools/generate_character_variants.py [--preview out.png]
"""
from __future__ import annotations

import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
GODOT = ROOT / "Godot"
SHEET = GODOT / "art/characters/default_player_sheet.png"
BASE_OUT = GODOT / "art/characters/character_base_compact.png"
MASK_OUT = GODOT / "art/characters/character_style_masks.png"
CAST_OUT = GODOT / "art/characters/npc_cast_atlas.png"
PALETTE_OUT = GODOT / "scripts/character_palettes.gd"
LEGACY = [GODOT / "art/characters/player_style_masks.png"]

FRAME_W, FRAME_H = 160, 240
FOOT = (80, 232)
FACINGS = ["down", "left", "right", "up"]
# Same per-facing walk cycle as DefaultPlayerSheet.WALK_SOURCE_ORDER: idle,
# then stride, pass, stride, pass picked from the seven authored walk poses.
# The side facings are rigged instead (SIDE_RIG); their order here is only
# what the legacy runtime sheet shows.
WALK_ORDER = {
    "down": [1, 3, 2, 4],
    "left": [2, 3, 5, 4],
    "right": [5, 2, 6, 4],
    "up": [1, 4, 3, 5],
}
# v0.234 Front and back walk on the same eight-pose timing as the rigged side
# views: each authored stride is followed by a "down" copy with the body sunk
# onto the legs (dipped()), and each passing pose is held for the passing and
# up beats (the runtime lifts those one screen pixel). (authored index, dip)
END_WALK_CYCLE = [(0, False), (0, True), (1, False), (1, False),
                  (2, False), (2, True), (3, False), (3, False)]
WALK_POSE_COUNT = len(END_WALK_CYCLE)
POSES = 1 + WALK_POSE_COUNT + 1  # idle, eight walk poses, the ride pose
RIDE_POSE = POSES - 1
HEAD_FRACTION = 0.40  # top of the figure taken from the idle pose
COMPACT_W, COMPACT_H = FRAME_W * POSES, FRAME_H * len(FACINGS)
FRAME_REGIONS = {
    "down": [(58, 41, 125, 216), (250, 40, 125, 219), (434, 41, 125, 217), (618, 40, 124, 218), (803, 41, 124, 217), (983, 40, 125, 218), (1167, 40, 124, 219), (1354, 40, 124, 218)],
    "left": [(60, 273, 131, 221), (251, 273, 128, 221), (436, 273, 131, 221), (618, 273, 135, 221), (803, 274, 131, 221), (988, 273, 130, 221), (1170, 274, 133, 220), (1354, 274, 128, 220)],
    "right": [(54, 511, 132, 225), (246, 511, 133, 225), (432, 511, 133, 225), (614, 511, 133, 225), (802, 511, 134, 225), (985, 511, 137, 225), (1161, 511, 142, 225), (1355, 511, 133, 225)],
    "up": [(56, 745, 131, 222), (245, 745, 130, 225), (431, 745, 128, 225), (614, 745, 130, 225), (798, 745, 129, 225), (979, 745, 131, 225), (1163, 745, 133, 225), (1354, 745, 130, 222)],
}

C_REMOVED, C_BASE, C_SKIN, C_HAIR, C_ACCENT, C_ARMOR, C_SCOUTER, C_OUTLINE, C_HAT = range(9)
CLASS_SCALE = 16
OUTLINE_RGB = (14, 13, 13)

SHADE_WINDOWS = {C_SKIN: (0.20, 0.80), C_HAIR: (0.03, 0.34), C_ACCENT: (0.45, 1.0), C_ARMOR: (0.55, 1.0), C_SCOUTER: (0.25, 1.0)}

HAIR_STYLES = ["Spiky", "Short Crop", "Long", "Top Bun", "Mohawk", "Buzz Cut", "Ponytail", "Hard Hat"]
S_SPIKY, S_CROP, S_LONG, S_BUN, S_MOHAWK, S_BUZZ, S_PONY, S_HAT = range(len(HAIR_STYLES))

SKIN_RAMPS = [
    ("Deep", ["2b1710", "4a2a1c", "643a27", "7e4c33", "9a6245"]),
    ("Rich", ["3a2016", "5c3523", "7a4a31", "96603f", "b07a55"]),
    ("Medium", ["4f2c1c", "77462d", "9a5d3c", "b9774f", "d29468"]),
    ("Warm", ["6a3d26", "98603f", "b87750", "d39469", "e8b088"]),
    ("Light", ["8a5a40", "b8805e", "d59a73", "e8b38c", "f6caa6"]),
    ("Fair", ["a0705a", "cf9b7c", "e7b690", "f4ccaa", "ffe0c6"]),
]
HAIR_RAMPS = [
    ("Black", ["0d0d0f", "1d1c1f", "2e2c31", "45424a", "5e5a63"]),
    ("Dark Brown", ["1f130c", "3a2416", "553522", "704831", "8c5e42"]),
    ("Auburn", ["3a1408", "62240f", "8a3617", "ad4c22", "cf6a35"]),
    ("Blonde", ["5c4318", "8a6828", "b38f3c", "d4b25c", "ecd28a"]),
    ("Silver", ["3c3f45", "62666e", "8c9098", "b4b8bf", "dcdfe4"]),
    ("Teal Dye", ["0b3a3c", "13605f", "1f8784", "36ada6", "64d3c8"]),
    ("Pink Dye", ["4a1030", "7a1f50", "a83472", "cf5294", "ee7fb6"]),
]
ARMOR_COLORS = [
    ("White", "f4f6f7"), ("Graphite", "5a6168"), ("Navy", "34507a"), ("Khaki", "c2ad7e"),
    ("Teal", "3f8f8a"), ("Burgundy", "8a3446"), ("Denim", "5d7fa8"), ("Sand", "e0d3b4"),
]
HAT_DEFAULT = "f2c230"

# The cast: every non-player character in the live game, in the player's build.
# key: "" for generic street reps, or a stable id the world matches on.
# (key, name, skin, style, hair colour, armour hex, accent hex, lens hex, hat hex)
NPC_CAST = [
    ("juno", "Juno Kade", 4, S_CROP, 1, "34507a", "e9b53c", "7fe7ef", HAT_DEFAULT),
    ("imani", "Imani Vale", 1, S_BUN, 0, "4f6a96", "f08a2c", "ffd23e", HAT_DEFAULT),
    ("rook", "Rook Calder", 3, S_HAT, 1, "3a3f58", "f07a2c", "ffd36e", "f2c230"),
    ("field_operator", "Field Operator", 2, S_HAT, 0, "3b4148", "36c6c0", "52e7ff", "f26a1f"),
    ("role0", "Campus Lead", 0, S_HAT, 0, "1e5aa8", "e9b53c", "ffd36e", "e9b53c"),
    ("role1", "Campus Analyst", 4, S_LONG, 2, "7b2d8e", "ff66c4", "bd8cff", HAT_DEFAULT),
    ("role2", "Campus Engineer", 2, S_CROP, 0, "16705a", "39ff75", "39ff75", HAT_DEFAULT),
    ("role3", "Campus Planner", 5, S_HAT, 3, "9b3b31", "ffd36e", "52e7ff", "e6e8eb"),
    ("role4", "Campus Security", 3, S_BUZZ, 0, "344252", "9bb6c4", "ff5c68", HAT_DEFAULT),
    ("role5", "Campus Surveyor", 4, S_PONY, 1, "687b56", "e5a84b", "ffd36e", HAT_DEFAULT),
    ("role6", "Campus Technician", 2, S_HAT, 1, "be4e24", "f4c054", "52e7ff", "f26a1f"),
    ("role7", "Campus Hydro Lead", 1, S_BUN, 5, "24737e", "4df0ff", "4df0ff", HAT_DEFAULT),
    ("", "Maya Okafor", 0, S_LONG, 0, "34507a", "f2c230", "52e7ff", HAT_DEFAULT),
    ("", "Theo Lindqvist", 5, S_CROP, 3, "5a6168", "4b7cff", "52e7ff", HAT_DEFAULT),
    ("", "Priya Raman", 2, S_BUN, 0, "3f8f8a", "ff66c4", "ffd36e", HAT_DEFAULT),
    ("", "Diego Alvarez", 3, S_MOHAWK, 1, "f4f6f7", "ff5c68", "39ff75", HAT_DEFAULT),
    ("", "Hana Sato", 4, S_PONY, 0, "8a3446", "bd8cff", "bd8cff", HAT_DEFAULT),
    ("", "Kwame Mensah", 1, S_BUZZ, 0, "c2ad7e", "39ff75", "39ff75", HAT_DEFAULT),
    ("", "Elena Petrova", 5, S_LONG, 4, "5d7fa8", "52e7ff", "52e7ff", HAT_DEFAULT),
    ("", "Jamal Brooks", 0, S_SPIKY, 1, "5a6168", "ff8d28", "ff8d28", HAT_DEFAULT),
    ("", "Sofia Reyes", 3, S_LONG, 2, "e0d3b4", "3fb6a0", "ffd36e", HAT_DEFAULT),
    ("", "Arjun Mehta", 2, S_CROP, 0, "34507a", "ffd36e", "52e7ff", HAT_DEFAULT),
    ("", "Nia Walker", 1, S_BUN, 6, "f4f6f7", "ff66c4", "ff66c4", HAT_DEFAULT),
    ("", "Lukas Weber", 4, S_MOHAWK, 5, "5a6168", "39ff75", "39ff75", HAT_DEFAULT),
    ("", "Grace Liu", 5, S_PONY, 0, "3f8f8a", "ffd36e", "52e7ff", HAT_DEFAULT),
    ("", "Tomas Silva", 3, S_HAT, 1, "34507a", "f26a1f", "52e7ff", "f4f6f7"),
    ("", "Zainab Yusuf", 0, S_PONY, 0, "8a3446", "f2c230", "ffd23e", HAT_DEFAULT),
    ("", "Owen Clarke", 5, S_BUZZ, 2, "c2ad7e", "4b7cff", "52e7ff", HAT_DEFAULT),
]

CAST_CELL = (60, 90)
CAST_FOOT = (30, 87)
CAST_COLUMNS = 7


# ---------------------------------------------------------------------------
# helpers
# ---------------------------------------------------------------------------

def rgb(hexs: str) -> np.ndarray:
    return np.array([int(hexs[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


def hsv(a: np.ndarray):
    c = a[..., :3].astype(np.float32) / 255.0
    mx = c.max(-1)
    mn = c.min(-1)
    d = mx - mn
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    h = np.zeros_like(mx)
    m = d > 1e-6
    hr = (mx == r) & m
    hg = (mx == g) & m & ~hr
    hb = m & ~hr & ~hg
    h[hr] = ((g - b)[hr] / d[hr]) % 6
    h[hg] = ((b - r)[hg] / d[hg]) + 2
    h[hb] = ((r - g)[hb] / d[hb]) + 4
    h /= 6.0
    s = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    return h, s, mx


def flood(mask: np.ndarray, seeds: np.ndarray) -> np.ndarray:
    out = np.zeros_like(mask)
    q = deque(zip(*np.nonzero(seeds & mask)))
    for y, x in q:
        out[y, x] = True
    h, w = mask.shape
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not out[ny, nx]:
                out[ny, nx] = True
                q.append((ny, nx))
    return out


def largest_component(mask: np.ndarray) -> np.ndarray:
    """Keep only the largest 4-connected component (drops stray islands)."""
    seen = np.zeros_like(mask)
    best = np.zeros_like(mask)
    best_n = 0
    for y, x in zip(*np.nonzero(mask)):
        if seen[y, x]:
            continue
        seed = np.zeros_like(mask)
        seed[y, x] = True
        comp = flood(mask, seed)
        seen |= comp
        n = int(comp.sum())
        if n > best_n:
            best, best_n = comp, n
    return best


def neighbours_any(mask: np.ndarray) -> np.ndarray:
    nb = np.zeros_like(mask)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nb |= np.roll(np.roll(mask, dy, 0), dx, 1)
    return nb


def neighbours_all(mask: np.ndarray) -> np.ndarray:
    nb = np.ones_like(mask)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nb &= np.roll(np.roll(mask, dy, 0), dx, 1)
    return nb


def torso_anchor_x(crop: np.ndarray) -> float:
    """Same rule as DefaultPlayerSheet.body_anchor_x(): mean x of solid pixels
    in the 38%-46% neck band, which no swinging arm or leg crosses, so walk
    poses do not wobble sideways or jump when turning."""
    h = crop.shape[0]
    band = crop[int(h * 0.38):int(h * 0.46), :, 3] > 140
    xs = np.nonzero(band)[1]
    return float(np.round(xs.mean())) if len(xs) else crop.shape[1] * 0.5


def place_crop(crop: np.ndarray) -> np.ndarray:
    """One source crop in a FRAME_W x FRAME_H cell, feet on FOOT, neck centred."""
    h, w = crop.shape[:2]
    cell = np.zeros((FRAME_H, FRAME_W, 4), np.uint8)
    ox, oy = int(round(FOOT[0] - torso_anchor_x(crop))), FOOT[1] - h
    ox = max(0, min(FRAME_W - w, ox))
    cell[oy:oy + h, ox:ox + w] = crop
    return cell


def steady_head(walk: np.ndarray, idle: np.ndarray) -> np.ndarray:
    """Give a walk pose the idle pose's head.

    Each authored pose redraws hair, face and headphones slightly differently,
    so the head shimmered from frame to frame. The idle head is laid over the
    walk pose at the offset (within 5 px) where it best matches the pose's own
    head, which keeps the pose's natural bob but makes the head identical."""
    rows = np.nonzero((idle[:, :, 3] > 140).any(1))[0]
    top, bottom = int(rows[0]), int(rows[-1])
    cut = top + int((bottom - top) * HEAD_FRACTION)
    best = None
    for dy in range(-5, 6):
        for dx in range(-5, 6):
            moved = np.roll(np.roll(idle, dy, 0), dx, 1)
            diff = np.abs(moved[top + 5:cut - 2].astype(np.int32) - walk[top + 5:cut - 2].astype(np.int32)).sum()
            if best is None or diff < best[0]:
                best = (diff, dx, dy)
    _, dx, dy = best
    out = walk.copy()
    out[:cut + dy] = np.roll(np.roll(idle, dy, 0), dx, 1)[:cut + dy]
    return out


END_HIP_ROW = 165  # front/back: legs start under this row (compact px)
END_LEG_COLS = (48, 113)  # front/back: the legs' columns, between the hands
END_DIP = 3  # compact px the body sinks at a down pose (about one screen px)


def dipped(cell: np.ndarray) -> np.ndarray:
    """A front/back pose with everything but the legs sunk END_DIP px, drawn
    over the legs: the knees take the weight after a heel strike."""
    yy, xx = np.mgrid[0:FRAME_H, 0:FRAME_W]
    legs = (yy >= END_HIP_ROW) & (xx >= END_LEG_COLS[0]) & (xx < END_LEG_COLS[1])
    lower = np.where(legs[..., None], cell, 0).astype(np.uint8)
    upper = np.where(legs[..., None], 0, cell).astype(np.uint8)
    return over(lower, shifted(upper, 0, END_DIP))


def compact_frames(sheet: np.ndarray):
    """Yield (facing, pose, cell RGBA 240x160) with feet at FOOT."""
    for facing in FACINGS:
        def crop(idx: int) -> np.ndarray:
            x, y, w, h = FRAME_REGIONS[facing][idx]
            return sheet[y:y + h, x:x + w]
        idle = place_crop(crop(0))
        yield facing, 0, idle
        if facing in SIDE_RIG:
            for pose, cell in enumerate(side_walk_frames(sheet, facing), start=1):
                yield facing, pose, cell
            yield facing, RIDE_POSE, side_ride_frame(sheet, facing)[0]
            continue
        authored = [steady_head(place_crop(crop(idx)), idle) for idx in WALK_ORDER[facing]]
        for pose, (src, dip) in enumerate(END_WALK_CYCLE, start=1):
            cell = authored[src]
            yield facing, pose, (dipped(cell) if dip else cell)
        RIDE_POINTS[facing] = dict(hip=to_display((FOOT[0], RIDE_END_HIP - 6)))
        yield facing, RIDE_POSE, end_ride_frame(idle)


# ---------------------------------------------------------------------------
# riding pose (v0.208)
# ---------------------------------------------------------------------------
# The last column of every facing is the rider on the motorcycle, posed from
# the same parts as the walk, so every outfit, hair style and colour carries
# over:
#   * side on: the thighs turn forward from the hip to knees raised level with
#     it, the knee pads and boots hang straight below them onto the pegs, and
#     the near arm turns forward from the shoulder to reach the grip;
#   * front and back: the legs split at the middle and move out and up, as a
#     seated rider's knees do, under the unchanged body and arms.
# RIDE_POINTS records, per facing, the hip (pinned to the seat) and for the
# side facings the grip and the sole of the near boot, in display-cell pixels,
# so the runtime can lay the seat, bars and pegs under them.
RIDE_KNEE_FORWARD = 30  # knee ahead of the hip (compact px)
RIDE_KNEE_RISE = 3  # knee this far below the hip
RIDE_FAR_BACK = 7  # the far knee a little behind the near one
RIDE_ARM = 78  # degrees the near arm turns forward from hanging
RIDE_END_HIP = 172  # front/back: legs start under this row
RIDE_END_SPREAD, RIDE_END_RISE = 7, 14
RIDE_POINTS: dict = {}


def to_display(pt) -> tuple:
    k = CAST_CELL[0] / FRAME_W
    return (round(CAST_FOOT[0] + (float(pt[0]) - FOOT[0]) * k, 2), round(CAST_FOOT[1] + (float(pt[1]) - FOOT[1]) * k, 2))


def side_ride_frame(sheet: np.ndarray, facing: str):
    legs = side_legs(sheet)
    near, far = legs["near"], legs["far"]
    idle, dx = rig_idle(sheet, facing)
    body, arm, pad, pivot = side_upper(idle, SIDE_RIG[facing])
    d = 1 if facing == "right" else -1
    hip = (near["hip"] + far["hip"]) / 2
    lift = near["knee"][1] - (hip[1] + RIDE_KNEE_RISE)
    knee_x = hip[0] + RIDE_KNEE_FORWARD
    far_img = posed_leg(far, far["hip"], knee_x - RIDE_FAR_BACK, far["knee"][1] - (hip[1] + RIDE_KNEE_RISE))
    far_img[..., :3] = (far_img[..., :3] * FAR_SHADE).astype(np.uint8)
    near_img = posed_leg(near, near["hip"], knee_x, lift)
    lower = over(far_img, near_img)
    sole = np.array([knee_x + (np.nonzero(near["boot"][..., 3] > 0)[1].mean() - near["knee"][0]), FOOT[1] - lift])
    if d < 0:
        lower = shifted(np.ascontiguousarray(lower[:, ::-1]), LEFT_LEG_SHIFT, 0)
        mirror = lambda q: np.array([FRAME_W - 1 - q[0] + LEFT_LEG_SHIFT, q[1]])
        hip, sole = mirror(hip), mirror(sole)
    cell = over(lower, body)
    deg = -d * RIDE_ARM
    cell = over(cell, turned(arm, pivot, pivot, deg / 2))
    cell = over(cell, turned(arm, pivot, pivot, deg))
    cell = over(cell, pad)
    # The glove: the lowest part of the hanging arm, turned with it.
    ay, ax = np.nonzero(arm[..., 3] > 140)
    low = ay > ay.max() - 16
    g = np.array([ax[low].mean(), ay[low].mean()]) - pivot
    c, sn = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    grip = pivot + [c * g[0] - sn * g[1], sn * g[0] + c * g[1]]
    shift = np.array([dx, 0])
    RIDE_POINTS[facing] = dict(hip=to_display(hip + shift), grip=to_display(grip + shift), foot=to_display(sole + shift))
    return shifted(seal(cell), dx, 0), RIDE_POINTS[facing]


def end_ride_frame(idle: np.ndarray) -> np.ndarray:
    yy, xx = np.mgrid[0:FRAME_H, 0:FRAME_W]
    solid = idle[..., 3] > 0
    legs = solid & (((yy >= RIDE_END_HIP) & (xx >= 52) & (xx < 108)) | (yy >= 193))
    body = keep(idle, solid & ~legs)
    left = shifted(keep(idle, legs & (xx < FRAME_W // 2)), -RIDE_END_SPREAD, -RIDE_END_RISE)
    right = shifted(keep(idle, legs & (xx >= FRAME_W // 2)), RIDE_END_SPREAD, -RIDE_END_RISE)
    return seal(over(over(left, right), body))


# ---------------------------------------------------------------------------
# side-view walk
# ---------------------------------------------------------------------------
# Every side walk pose in the approved sheet leads with the same (near) leg:
# the legs never pass each other, so in any order the side walk read as a limp
# or a shuffle. The side walk is rigged from the standing side pose instead:
#   * the right-facing standing legs are split along the outline they share
#     into a far and a near leg, each a thigh, a knee pad and a boot;
#   * the thigh turns (and stretches a little) from the hip to the knee, and
#     the knee pad and boot move with the knee as one piece, so a leg always
#     stays whole from hip to toe;
#   * the arm below the shoulder pad swings from the shoulder, against the legs.
# The poses follow the classic eight-pose cycle (v0.234; contact, down,
# passing, up for each leg: WALK_LEG_PATH):
#   pose 1  contact: near leg forward, far leg back, near arm back
#   pose 2  down: near knee takes the weight, far toe peels off, body dips
#   pose 3  passing: near leg straight, far foot lifted under the hip
#           (the runtime lifts passing and up poses one screen pixel:
#           world_v165.gd _walker_rect)
#   pose 4  up: near leg pushes off behind, far leg reaches forward
#   poses 5-8  the same with the legs swapped
# The left facing keeps its own head, body and arm and walks on the same legs
# mirrored, because its standing pose hides most of the far boot.
SIDE_RIG = {
    # Cell coordinates in each facing's standing pose. hip: first row of the
    # legs under the belt; arm: the near arm (x0, x1, y0, y1) from the shoulder
    # pad down; pad: where to find the shoulder pad; far_hand: the dark far hand
    # hanging below the belt, left out while walking (it is behind the body).
    "right": dict(hip=166, arm=(38, 73, 120, 192), pad=(40, 90, 105, 145), far_hand=(104, 122, 138, 188)),
    "left": dict(hip=168, arm=(84, 120, 120, 192), pad=(70, 120, 105, 145), far_hand=(40, 60, 138, 188)),
}
LEG_SEAM = (80, 98)  # columns the seam between the right-facing legs may use
LEFT_LEG_SHIFT = 3  # mirrored legs sit this much right under the left body
WALK_STRIDE = 30  # knee distance from the centre at contact (compact px)
WALK_STEPS = 8  # poses in one full cycle (two steps)
# Per pose, the near leg's (knee x from the centre, foot lift, toe-down
# degrees); the far leg runs the same path half a cycle later. While a foot is
# planted (poses 1-5) it moves back at an even rate, so it stays put on the
# ground at the runtime's stride length (PlayerWalker.STRIDE_DISTANCE); then
# it peels up, swings through under the hip and reaches forward again.
WALK_LEG_PATH = [
    (WALK_STRIDE, 0, 0),             # contact: heel strikes ahead
    (WALK_STRIDE * 0.5, 0, 0),       # down: weight taken
    (0, 0, 0),                       # passing: straight under the hip
    (-WALK_STRIDE * 0.5, 0, 0),      # up: pushing the body forward
    (-WALK_STRIDE, 0, 0),            # other foot's contact: toe still down behind
    (-WALK_STRIDE * 0.55, 7, 26),    # toe-off: the foot peels up behind
    (0, 11, 12),                     # swing: lifted foot passes under the hip
    (WALK_STRIDE * 0.65, 5, -6),     # reach: leg forward, toe up for the heel
]
# Body (head, torso, arms) rise per pose in compact px: it sinks about one
# screen pixel at the down poses, so the knees read as taking the weight.
WALK_BODY_DIP = [0, -3, 0, 0, 0, -3, 0, 0]
ARM_SWING = 14  # degrees either way at contact
HIP_FOLLOW = 0.35  # how far a hip follows its knee forward or back
FAR_SHADE = 0.88  # the far leg a little darker, so crossing legs read apart
CUT_OUTLINE = np.array([*OUTLINE_RGB, 255], np.uint8)


def rig_idle(sheet: np.ndarray, facing: str):
    """(standing pose, dx): the standing side pose placed the way SIDE_RIG's
    coordinates were measured (centred on the 45%-80% torso band), and how far
    the finished walk frames move so their neck lines up with the idle frame,
    which place_crop() centres on the neck band."""
    x, y, w, h = FRAME_REGIONS[facing][0]
    crop = sheet[y:y + h, x:x + w]
    xs = np.nonzero(crop[int(h * 0.45):int(h * 0.80), :, 3] > 140)[1]
    torso = float(np.round(xs.mean())) if len(xs) else w * 0.5

    def left(anchor: float) -> int:
        return max(0, min(FRAME_W - w, int(round(FOOT[0] - anchor))))
    cell = np.zeros((FRAME_H, FRAME_W, 4), np.uint8)
    ox, oy = left(torso), FOOT[1] - h
    cell[oy:oy + h, ox:ox + w] = crop
    return cell, left(torso_anchor_x(crop)) - ox


def box(x0: int, x1: int, y0: int, y1: int) -> np.ndarray:
    m = np.zeros((FRAME_H, FRAME_W), bool)
    m[y0:y1, x0:x1] = True
    return m


def orange(cell: np.ndarray) -> np.ndarray:
    """The approved sheet's accent orange (knee and shoulder pads, boots)."""
    r, g, b = (cell[..., i].astype(int) for i in range(3))
    return (cell[..., 3] > 140) & (r > 150) & (r - g > 45) & (b < 110)


def components(mask: np.ndarray) -> list:
    out = []
    left = mask.copy()
    while left.any():
        seed = np.zeros_like(mask)
        y, x = np.argwhere(left)[0]
        seed[y, x] = True
        comp = flood(mask, seed)
        out.append(comp)
        left &= ~comp
    return out


def filled(mask: np.ndarray) -> np.ndarray:
    """mask with its holes (such as a pad's highlight) filled in."""
    ys, xs = np.nonzero(mask)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    inside = np.zeros_like(mask)
    inside[y0:y1, x0:x1] = True
    edge = inside & ~neighbours_all(inside)
    outside = flood(inside & ~mask, edge)
    return mask | (inside & ~outside)


def keep(cell: np.ndarray, mask: np.ndarray) -> np.ndarray:
    return np.where(mask[..., None], cell, 0).astype(np.uint8)


def shifted(a: np.ndarray, dx: int, dy: int) -> np.ndarray:
    out = np.zeros_like(a)
    h, w = a.shape[:2]
    ys0, ys1, xs0, xs1 = max(0, -dy), min(h, h - dy), max(0, -dx), min(w, w - dx)
    out[ys0 + dy:ys1 + dy, xs0 + dx:xs1 + dx] = a[ys0:ys1, xs0:xs1]
    return out


def leg_seam(cell: np.ndarray, lo: int, hi: int, top: int) -> np.ndarray:
    """Per row, the column of the darkest top-to-bottom path between the legs:
    the outline the two legs share."""
    cost = np.where(cell[..., 3] > 140, cell[..., :3].max(-1), 0).astype(float)
    mid = (lo + hi) / 2
    dp = np.full((FRAME_H, FRAME_W), 1e9)
    back = np.zeros((FRAME_H, FRAME_W), int)
    dp[top, lo:hi + 1] = cost[top, lo:hi + 1]
    for y in range(top + 1, FRAME_H):
        for x in range(lo, hi + 1):
            px = min(range(max(lo, x - 1), min(hi, x + 1) + 1), key=lambda q: dp[y - 1, q])
            dp[y, x] = dp[y - 1, px] + cost[y, x] + 0.5 * abs(x - mid)
            back[y, x] = px
    seam = np.zeros(FRAME_H, int)
    x = int(np.argmin(dp[FRAME_H - 1, lo:hi + 1])) + lo
    for y in range(FRAME_H - 1, top - 1, -1):
        seam[y] = x
        x = back[y, x]
    seam[:top] = seam[top]
    return seam


def side_upper(idle: np.ndarray, spec: dict):
    """(body, arm, shoulder pad, shoulder pivot) of a standing side pose; the
    body leaves out the legs and the far hand."""
    yy = np.mgrid[0:FRAME_H, 0:FRAME_W][0]
    solid = idle[..., 3] > 0
    dark = idle[..., :3].max(-1)
    pad = filled(max(components(orange(idle) & box(*spec["pad"])), key=lambda c: int(c.sum())))
    py, px = np.nonzero(pad)
    pivot = np.array([px.mean(), py.mean()])
    pad = pad | (neighbours_any(pad) & (dark < 60))
    arm = box(*spec["arm"]) & solid & ~pad & ~(orange(idle) & (yy > 182))
    arm_img = keep(idle, arm)
    # Under the pad the arm goes on in its sleeve colour, so a turned arm
    # never opens a gap below the shoulder.
    x0, x1, _, y1 = spec["arm"]
    sleeve = idle[arm & (yy > py.max()) & (yy <= py.max() + 8) & (idle[..., 3] > 200)][:, :3]
    arm_img[box(x0 + 6, x1 - 2, int(pivot[1]) - 4, y1) & pad] = (*np.median(sleeve, 0).astype(np.uint8), 255)
    legs = (yy >= spec["hip"]) & solid & ~arm
    hand = box(*spec["far_hand"]) & (dark < 75) & ~orange(idle) & (yy >= spec["hip"] - 12)
    return keep(idle, solid & ~arm & ~legs & ~hand), arm_img, keep(idle, pad), pivot


def side_legs(sheet: np.ndarray) -> dict:
    """The right-facing standing legs as far and near legs: thigh, knee pad and
    boot images, with hip and knee points."""
    idle = rig_idle(sheet, "right")[0]
    spec = SIDE_RIG["right"]
    yy, xx = np.mgrid[0:FRAME_H, 0:FRAME_W]
    dark = idle[..., :3].max(-1)
    top = spec["hip"] - 8
    hand = box(*spec["far_hand"]) & (dark < 75) & ~orange(idle) & (yy >= spec["hip"] - 12)
    arm = box(*spec["arm"]) & ~(orange(idle) & (yy > 182))
    legs = (idle[..., 3] > 0) & (yy >= top) & ~arm & ~hand
    seam = leg_seam(idle, LEG_SEAM[0], LEG_SEAM[1], top)
    out = {}
    for name, m in (("far", legs & (xx < seam[:, None])), ("near", legs & (xx >= seam[:, None]))):
        pads = [c for c in components(orange(idle) & m & (yy >= 176) & (yy <= 200)) if c.sum() > 30]
        pad = filled(min(pads, key=lambda c: abs(np.nonzero(c)[0].mean() - 189)))
        py, px = np.nonzero(pad)
        knee = np.array([px.mean(), py.mean()])
        for _ in range(3):
            pad = pad | (neighbours_any(pad) & m & (dark < 60) & (yy <= py.max() + 2))
        white = m & (yy >= spec["hip"]) & (yy < spec["hip"] + 4) & (idle[..., :3].min(-1) > 150)
        hip = np.array([np.nonzero(white)[1].mean(), spec["hip"] - 6.0])
        thigh = m & ~pad & (yy < knee[1])
        if name == "far":
            # Its share of the outline along the seam would show as a dark
            # slash once the near thigh swings off it; seal() redraws the edge.
            thigh &= ~((xx >= seam[:, None] - 4) & (dark < 60))
        out[name] = dict(thigh=keep(idle, thigh), boot=keep(idle, m & ~pad & (yy >= knee[1])),
                         pad=keep(idle, pad), hip=hip, knee=knee)
    return out


def warp(src: np.ndarray, inverse) -> np.ndarray:
    """Nearest-neighbour warp (keeps the sheet's own colours); inverse maps
    output x, y grids to source x, y."""
    yy, xx = np.mgrid[0:FRAME_H, 0:FRAME_W].astype(float)
    sx, sy = inverse(xx, yy)
    sx, sy = np.round(sx).astype(int), np.round(sy).astype(int)
    ok = (sx >= 0) & (sx < FRAME_W) & (sy >= 0) & (sy < FRAME_H)
    out = np.zeros_like(src)
    out[ok] = src[sy[ok], sx[ok]]
    return out


def turned(src: np.ndarray, p0, p1, deg: float = 0.0) -> np.ndarray:
    """src moved so p0 lands on p1, turned deg clockwise about it."""
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    return warp(src, lambda x, y: (p0[0] + c * (x - p1[0]) + s * (y - p1[1]),
                                   p0[1] - s * (x - p1[0]) + c * (y - p1[1])))


def stretched(src: np.ndarray, a0, b0, a1, b1) -> np.ndarray:
    """src with the segment a0-b0 laid on a1-b1: turned, and stretched along it."""
    d0, d1 = np.subtract(b0, a0), np.subtract(b1, a1)
    u0, u1 = d0 / np.hypot(*d0), d1 / np.hypot(*d1)
    k = np.hypot(*d1) / np.hypot(*d0)

    def inverse(x, y):
        vx, vy = x - a1[0], y - a1[1]
        along = (vx * u1[0] + vy * u1[1]) / k
        across = -vx * u1[1] + vy * u1[0]
        return a0[0] + along * u0[0] - across * u0[1], a0[1] + along * u0[1] + across * u0[0]
    return warp(src, inverse)


def over(dst: np.ndarray, src: np.ndarray) -> np.ndarray:
    a = src[..., 3:4].astype(np.float32) / 255
    out = dst.astype(np.float32)
    out[..., :3] = src[..., :3] * a + out[..., :3] * (1 - a)
    out[..., 3] = np.maximum(out[..., 3], src[..., 3])
    return out.astype(np.uint8)


def posed_leg(leg: dict, hip, knee_x: float, lift: float = 0.0, toe: float = 0.0) -> np.ndarray:
    """A whole leg: knee pad and boot moved to knee_x (lifted, the boot turned
    toe degrees toe-down about the knee), the thigh turned to reach it."""
    k0 = leg["knee"]
    k1 = np.array([knee_x, k0[1] - lift])
    img = stretched(leg["thigh"], leg["hip"], k0, hip, k1)
    img = over(img, turned(leg["boot"], k0, k1, toe))
    return over(img, turned(leg["pad"], k0, k1))


def seal(cell: np.ndarray) -> np.ndarray:
    """Outline art left touching empty space; drop halo and lone pixels."""
    out = cell.copy()
    for _ in range(2):
        solid = out[..., 3] >= 230
        out[(out[..., 3] > 0) & ~solid & ~neighbours_any(solid)] = 0
    bright = (out[..., 3] >= 230) & (out[..., :3].max(-1) > 45)
    out[(out[..., 3] < 90) & neighbours_any(bright)] = CUT_OUTLINE
    for _ in range(2):
        filled = out[..., 3] > 0
        count = sum(np.roll(np.roll(filled, dy, 0), dx, 1).astype(np.int32)
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        out[filled & (count < 2)] = 0
    return out


def side_walk_frames(sheet: np.ndarray, facing: str) -> list:
    """The eight walk poses for a side facing (see SIDE_RIG and WALK_LEG_PATH)."""
    legs = side_legs(sheet)
    near, far = legs["near"], legs["far"]
    mid = (near["knee"][0] + far["knee"][0]) / 2
    poses = []
    for k in range(WALK_STEPS):
        nx, nl, nt = WALK_LEG_PATH[k]
        fx, fl, ft = WALK_LEG_PATH[(k + WALK_STEPS // 2) % WALK_STEPS]
        # The arms swing against the legs: near leg forward, near arm back.
        swing = -ARM_SWING * float(np.cos(2 * np.pi * k / WALK_STEPS))
        poses.append(((mid + nx, nl, nt), (mid + fx, fl, ft), WALK_BODY_DIP[k], swing))
    idle, dx = rig_idle(sheet, facing)
    body, arm, pad, pivot = side_upper(idle, SIDE_RIG[facing])
    d = 1 if facing == "right" else -1
    frames = []
    for (nx, nl, nt), (fx, fl, ft), up, swing in poses:
        far_img = posed_leg(far, far["hip"] + [HIP_FOLLOW * (fx - far["knee"][0]), -up], fx, fl, ft)
        far_img[..., :3] = (far_img[..., :3] * FAR_SHADE).astype(np.uint8)
        near_img = posed_leg(near, near["hip"] + [HIP_FOLLOW * (nx - near["knee"][0]), -up], nx, nl, nt)
        lower = over(far_img, near_img)
        if d < 0:
            lower = shifted(np.ascontiguousarray(lower[:, ::-1]), LEFT_LEG_SHIFT, 0)
        cell = over(lower, shifted(body, 0, -up))
        # The arm drawn half-way first fills the wedge it opens against the body.
        shoulder = pivot - [0, up]
        cell = over(cell, turned(arm, pivot, shoulder, -d * swing / 2))
        cell = over(cell, turned(arm, pivot, shoulder, -d * swing))
        cell = over(cell, shifted(pad, 0, -up))
        frames.append(shifted(seal(cell), dx, 0))
    return frames


def crisp_fringe(cell: np.ndarray) -> np.ndarray:
    """The approved sheet has a soft brownish alpha fringe. Turn it into a
    crisp outline (or drop the faintest pixels) so recolours stay clean."""
    out = cell.copy()
    a = out[..., 3]
    out[(a > 0) & (a < 90)] = 0
    soft = (a >= 90) & (a < 230)
    out[soft] = (*OUTLINE_RGB, 255)
    return out


# ---------------------------------------------------------------------------
# classification and restyling
# ---------------------------------------------------------------------------

def ear_cups(headphones: np.ndarray, skin: np.ndarray) -> np.ndarray:
    """White head pixels in components that do not touch skin (not eye whites)."""
    out = np.zeros_like(headphones)
    seen = np.zeros_like(headphones)
    for y, x in zip(*np.nonzero(headphones)):
        if seen[y, x]:
            continue
        seed = np.zeros_like(headphones)
        seed[y, x] = True
        comp = flood(headphones, seed)
        seen |= comp
        if not (neighbours_any(comp) & ~comp & skin).any():
            out |= comp
    return out


def classify(cell: np.ndarray):
    h_, s_, v_ = hsv(cell)
    alpha = cell[..., 3]
    H, W = alpha.shape
    yy = np.arange(H)[:, None] * np.ones((1, W))
    opaque = alpha > 140
    head = yy < H * 0.48
    cls = np.zeros((H, W), np.uint8)
    cls[alpha > 0] = C_BASE
    accent = opaque & (h_ >= 0.025) & (h_ <= 0.115) & (s_ >= 0.78) & (v_ >= 0.48)
    skin = opaque & (yy < H * 0.52) & (h_ >= 0.025) & (h_ <= 0.115) & (s_ >= 0.30) & (s_ < 0.78) & (v_ >= 0.18) & (v_ <= 0.82)
    scouter = opaque & head & (h_ >= 0.22) & (h_ <= 0.48) & (s_ >= 0.45) & (v_ >= 0.28)
    white = opaque & (s_ < 0.16) & (v_ > 0.58)
    headphones = white & (yy < H * 0.47)
    armor = white & ~headphones
    dark = opaque & head & (s_ < 0.40) & (v_ < 0.36)
    top_rows = np.zeros_like(dark)
    top_rows[: int(H * 0.30)] = True
    hair = flood(dark, top_rows)
    outline = opaque & (v_ < 0.06) & (s_ < 0.5)
    # Outline pixels enclosed by hair are strand shading, not silhouette.
    inner = outline & neighbours_all(hair | outline) & neighbours_any(hair)
    hair = (hair & ~outline) | inner
    cls[accent] = C_ACCENT
    cls[armor] = C_ARMOR
    # The headphone ear cups share the white armour's colour, so the suit's
    # secondary colour recolours them too. Eye whites are also white and sit
    # in the head band, but they border skin; the ear cups never do.
    cls[ear_cups(headphones, skin)] = C_ARMOR
    cls[skin] = C_SKIN
    cls[scouter] = C_SCOUTER
    cls[hair] = C_HAIR
    cls[(alpha > 0) & (cls == C_BASE) & (v_ < 0.06)] = C_OUTLINE
    shade = np.zeros((H, W), np.float32)
    for c, (lo, hi) in SHADE_WINDOWS.items():
        m = cls == c
        shade[m] = np.clip((v_[m] - lo) / (hi - lo), 0, 1)
    shade[inner] = 0.02
    return cls, shade, dict(skin=skin, hair=hair, headphones=headphones, scouter=scouter, opaque=opaque)


def head_geometry(facing: str, parts: dict, shape):
    H, W = shape
    ys, xs = np.nonzero(parts["headphones"])
    skin_y, skin_x = np.nonzero(parts["skin"] & (np.arange(H)[:, None] < H * 0.42))
    hair_y, hair_x = np.nonzero(parts["hair"])
    ear_y = float(ys.mean()) if len(ys) else H * 0.30
    if facing in ("down", "up"):
        cx = float(xs.mean()) if len(xs) else float(hair_x.mean())
        rx = (xs.max() - xs.min()) / 2.0 - 3.0 if len(xs) else 30.0
    else:
        allx = np.concatenate([skin_x, xs]) if len(skin_x) else xs
        cx = (allx.min() + allx.max()) / 2.0
        rx = (allx.max() - allx.min()) / 2.0 + 1.0
    rx = float(np.clip(rx, 24.0, 44.0))
    face_side = {"left": -1, "right": 1}.get(facing, 0)
    return cx, ear_y, rx, face_side


def smooth_hair(cls: np.ndarray, shade: np.ndarray, radius: int = 2, keep: float = 0.35):
    hair = cls == C_HAIR
    if not hair.any():
        return cls, shade
    acc = np.zeros_like(shade)
    cnt = np.zeros_like(shade)
    for dy in range(-radius, radius + 1):
        for dx in range(-radius, radius + 1):
            acc += np.roll(np.roll(np.where(hair, shade, 0), dy, 0), dx, 1)
            cnt += np.roll(np.roll(hair.astype(np.float32), dy, 0), dx, 1)
    blurred = acc / np.maximum(cnt, 1)
    shade = shade.copy()
    shade[hair] = blurred[hair] * (1.0 - keep) + shade[hair] * keep
    return cls, shade


def restyle(facing: str, cell: np.ndarray, style: int):
    cls, shade, parts = classify(cell)
    if style == S_SPIKY:
        return smooth_hair(cls, shade, 1, 0.5)
    H, W = cls.shape
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    cx, ear_y, rx, face_side = head_geometry(facing, parts, (H, W))
    back = -face_side
    cy = ear_y - rx * 0.18
    tight = style in (S_BUZZ, S_HAT)
    ry = rx * (0.86 if tight else (0.92 if style == S_MOHAWK else 0.96))
    capx = rx + (1.0 if tight else 3.0)
    in_cap = ((xx - cx) / capx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0
    lower_head = (yy >= cy) & (((xx - cx) / (rx + 3.0)) ** 2 + ((yy - cy) / (rx * 1.02)) ** 2 <= 1.0)
    keep_zone = in_cap | lower_head
    if style == S_MOHAWK:
        band = np.abs(xx - cx) <= (rx * 0.28 if facing in ("down", "up") else rx * 0.55)
        keep_zone |= band & (yy < cy - ry * 0.35)
    protected = np.isin(cls, [C_SKIN, C_SCOUTER]) | parts["headphones"]
    head_zone = yy < ear_y + 2
    remove = head_zone & ~keep_zone & ~protected & (cls != C_REMOVED)
    if face_side != 0:
        trailing = (yy < ear_y + rx * 0.75) & (back * (xx - cx) > rx + 3.0)
        remove |= trailing & ~protected & ~np.isin(cls, [C_ARMOR, C_ACCENT, C_REMOVED])
    cls[remove] = C_REMOVED
    shade[remove] = 0

    hair_px = cls == C_HAIR
    if style in (S_MOHAWK, S_BUZZ) and facing in ("down", "up", "left", "right"):
        fade = hair_px & in_cap & (yy < cy + 2)
        if style == S_MOHAWK and facing in ("down", "up"):
            fade &= np.abs(xx - cx) > rx * 0.30
        # Close-cropped fade: darker, flatter hair instead of the spiky texture.
        shade[fade] = np.clip(shade[fade] * 0.30 + 0.06, 0, 1)

    added = np.zeros((H, W), bool)
    if style == S_LONG:
        length = rx * 1.5
        edge_wave = 2.5 * np.sin(xx * 0.35)
        if facing == "down":
            curtain = (yy >= cy) & (yy <= cy + length + edge_wave) & (
                ((xx >= cx - rx - 6) & (xx <= cx - rx * 0.58)) | ((xx >= cx + rx * 0.58) & (xx <= cx + rx + 6)))
            paint = curtain & ~np.isin(cls, [C_SKIN, C_SCOUTER]) & ~parts["headphones"]
        elif facing == "up":
            curtain = (yy >= cy) & (yy <= cy + length + edge_wave) & (np.abs(xx - cx) <= rx + 4)
            paint = curtain & ~parts["headphones"]
        else:
            lo, hi = sorted([cx + back * rx * 0.30, cx + back * (rx + 6)])
            curtain = (yy >= cy) & (yy <= cy + length + edge_wave) & (xx >= lo) & (xx <= hi)
            paint = curtain & ~np.isin(cls, [C_SKIN, C_SCOUTER]) & ~parts["headphones"]
        added |= paint
        strands = 0.46 + 0.06 * np.sin(xx * 0.5) - 0.26 * np.clip((yy - cy) / (rx * 1.5), 0, 1)
        shade[paint] = np.clip(strands[paint], 0.06, 0.85)
    if style in (S_BUN, S_PONY):
        r = rx * (0.44 if style == S_BUN else 0.36)
        if style == S_BUN:
            bx, by = cx + back * rx * 0.55, cy - ry - r * 0.20
        else:
            bx, by = cx + back * rx * 0.95, cy - ry * 0.35
        knot = ((xx - bx) ** 2 + (yy - by) ** 2) <= r * r
        if style == S_PONY:
            # Tail falls from the knot down behind the neck.
            tail_w = r * 0.75 * (1.0 - np.clip((yy - by) / (rx * 1.6), 0, 0.6))
            tail_x = bx + back * np.clip((yy - by) * 0.25, 0, rx * 0.35)
            knot |= (yy >= by) & (yy <= by + rx * 1.55) & (np.abs(xx - tail_x) <= tail_w)
            if facing in ("down",):
                knot &= False  # tail hidden behind the head from the front
        over = [C_REMOVED, C_BASE, C_OUTLINE, C_HAIR] + ([C_ARMOR, C_ACCENT] if facing == "up" else [])
        paint = knot & (np.isin(cls, over) | (yy < cy))
        paint &= ~parts["headphones"] & ~np.isin(cls, [C_SKIN, C_SCOUTER])
        added |= paint
        lit = np.clip(0.46 - ((xx - bx) * 0.5 + (yy - by) * 0.7) / (rx * 1.4), 0.06, 0.75)
        shade[paint] = lit[paint]
    if added.any():
        cls[added] = C_HAIR

    if style == S_HAT:
        # Hard hat: shell over the cropped head plus a brim at the hairline.
        dome = ((xx - cx) / (rx + 5.0)) ** 2 + ((yy - (cy + 1.0)) / (ry + 5.0)) ** 2 <= 1.0
        dome &= yy <= cy + (rx * 0.35 if facing == "up" else 2.0)
        brim_lo = cx - rx - 9.0 if face_side == 0 else (cx - rx - 4.0 if face_side > 0 else cx - rx - 14.0)
        brim_hi = cx + rx + 9.0 if face_side == 0 else (cx + rx + 14.0 if face_side > 0 else cx + rx + 4.0)
        brim = (yy >= cy - 1.0) & (yy <= cy + 4.0) & (xx >= brim_lo) & (xx <= brim_hi)
        hat = (dome | brim) & ~parts["headphones"]
        cls[hat] = C_HAT
        light = 0.62 - ((xx - cx) * 0.45 + (yy - cy) * 0.9) / (rx * 2.4)
        ridge = (np.abs(xx - cx - face_side * rx * 0.15) < 2.5) & dome & (yy < cy - 2)
        shade[hat] = np.clip(light[hat], 0.12, 0.95)
        shade[ridge] = np.clip(shade[ridge] + 0.25, 0, 1)
        shade[brim & hat] = np.clip(shade[brim & hat] * 0.75, 0.05, 1)

    # Smooth hair shading: the approved strands are high-contrast, which turns
    # into speckle once recoloured light (blonde, silver, dyes).
    cls, shade = smooth_hair(cls, shade)

    # Clean up: keep the single connected character, then re-outline every
    # restyled edge in the head so there are no stray or open pixels.
    alive = cls != C_REMOVED
    alive = largest_component(alive)
    cls[~alive] = C_REMOVED
    filled = cls != C_REMOVED
    edge = filled & ~neighbours_all(filled) & np.isin(cls, [C_HAIR, C_HAT]) & (yy < ear_y + rx * 1.8)
    cls[edge] = C_OUTLINE
    outside = ~filled & neighbours_any(filled & np.isin(cls, [C_HAIR, C_HAT])) & (yy < ear_y + rx * 1.8)
    cls[outside] = C_OUTLINE
    return cls, shade


# ---------------------------------------------------------------------------
# build
# ---------------------------------------------------------------------------

def build():
    sheet = np.array(Image.open(SHEET).convert("RGBA"))
    base = np.zeros((COMPACT_H, COMPACT_W, 4), np.uint8)
    masks = [np.zeros((COMPACT_H, COMPACT_W, 4), np.uint8) for _ in HAIR_STYLES]
    for facing, pose, raw in compact_frames(sheet):
        cell = crisp_fringe(raw)
        row = FACINGS.index(facing)
        oy, ox = row * FRAME_H, pose * FRAME_W
        base[oy:oy + FRAME_H, ox:ox + FRAME_W] = cell
        for style in range(len(HAIR_STYLES)):
            cls, shade = restyle(facing, cell, style)
            a = np.where(cls != C_REMOVED, 255, 0).astype(np.uint8)
            m = masks[style]
            m[oy:oy + FRAME_H, ox:ox + FRAME_W, 0] = cls * CLASS_SCALE
            m[oy:oy + FRAME_H, ox:ox + FRAME_W, 1] = (shade * 255).astype(np.uint8)
            m[oy:oy + FRAME_H, ox:ox + FRAME_W, 3] = a
    return base, masks


def ramp_color(stops: list[str], t: np.ndarray) -> np.ndarray:
    pts = np.stack([rgb(s) for s in stops])
    f = np.clip(t, 0, 1) * (len(stops) - 1)
    i = np.clip(np.floor(f).astype(int), 0, len(stops) - 2)
    k = (f - i)[..., None]
    return pts[i] * (1 - k) + pts[i + 1] * k


def tint_ramp(base_hex: str, t: np.ndarray, lo: float, hi: float) -> np.ndarray:
    base = rgb(base_hex)
    f = (lo + (hi - lo) * np.clip(t, 0, 1))[..., None]
    out = np.where(f <= 1.0, base * f, base + (255 - base) * (f - 1.0))
    return np.clip(out, 0, 255)


TINTS = {C_ARMOR: (0.62, 1.04), C_ACCENT: (0.55, 1.10), C_SCOUTER: (0.45, 1.15), C_HAT: (0.55, 1.12)}


def colourize(base: np.ndarray, mask: np.ndarray, look: dict) -> np.ndarray:
    """Python mirror of HashRaceCharacterVariants.build_compact_image()."""
    out = base.astype(np.float32).copy()
    cls = mask[..., 0] // CLASS_SCALE
    t = mask[..., 1].astype(np.float32) / 255.0
    out[..., 3] = mask[..., 3]
    fills = {
        C_SKIN: lambda tt: ramp_color(SKIN_RAMPS[look["skin"]][1], tt),
        C_HAIR: lambda tt: ramp_color(HAIR_RAMPS[look["hair_color"]][1], tt),
        C_ARMOR: lambda tt: tint_ramp(look["armor"], tt, *TINTS[C_ARMOR]),
        C_ACCENT: lambda tt: tint_ramp(look["accent"], tt, *TINTS[C_ACCENT]),
        C_SCOUTER: lambda tt: tint_ramp(look["lens"], tt, *TINTS[C_SCOUTER]),
        C_HAT: lambda tt: tint_ramp(look.get("hat", HAT_DEFAULT), tt, *TINTS[C_HAT]),
    }
    for c, fn in fills.items():
        m = cls == c
        if m.any():
            out[..., :3][m] = fn(t[m])
    out[..., :3][cls == C_OUTLINE] = OUTLINE_RGB
    out[cls == C_REMOVED] = 0
    return np.clip(out, 0, 255).astype(np.uint8)


def display_downscale(cell: np.ndarray, size=CAST_CELL) -> np.ndarray:
    """Premultiplied Lanczos to on-screen size, then a hard alpha edge.
    Mirrored at runtime by HashRaceCharacterVariants.display_atlas()."""
    f = cell.astype(np.float32)
    f[..., :3] *= f[..., 3:4] / 255.0
    r = np.array(Image.fromarray(np.clip(f, 0, 255).astype(np.uint8), "RGBA").resize(size, Image.LANCZOS)).astype(np.float32)
    a = r[..., 3:4]
    r[..., :3] = np.where(a > 0, r[..., :3] * 255.0 / np.maximum(a, 1), 0)
    keep = r[..., 3] >= 110
    r[..., 3] = np.where(keep, 255, 0)
    r[~keep, :3] = 0
    return np.clip(r, 0, 255).astype(np.uint8)


def look_of(person) -> dict:
    _, _, skin, style, hair, armor, accent, lens, hat = person
    return {"skin": skin, "hair_style": style, "hair_color": hair, "armor": armor, "accent": accent, "lens": lens, "hat": hat}


def cast_block(base, masks, person) -> np.ndarray:
    look = look_of(person)
    coloured = colourize(base, masks[look["hair_style"]], look)
    cw, ch = CAST_CELL
    block = np.zeros((ch * len(FACINGS), cw * POSES, 4), np.uint8)
    for row in range(len(FACINGS)):
        for pose in range(POSES):
            cell = coloured[row * FRAME_H:(row + 1) * FRAME_H, pose * FRAME_W:(pose + 1) * FRAME_W]
            block[row * ch:(row + 1) * ch, pose * cw:(pose + 1) * cw] = display_downscale(cell)
    return block


def build_cast(base, masks) -> np.ndarray:
    blocks = [cast_block(base, masks, p) for p in NPC_CAST]
    rows = (len(blocks) + CAST_COLUMNS - 1) // CAST_COLUMNS
    bh, bw = blocks[0].shape[:2]
    atlas = np.zeros((bh * rows, bw * CAST_COLUMNS, 4), np.uint8)
    for i, b in enumerate(blocks):
        r, c = divmod(i, CAST_COLUMNS)
        atlas[r * bh:(r + 1) * bh, c * bw:(c + 1) * bw] = b
    return atlas


def write_palettes() -> None:
    def ramp_list(ramps):
        return "\n".join('    {"name":"%s", "ramp":[%s]},' % (n, ", ".join('Color("%s")' % s for s in stops)) for n, stops in ramps)
    cast_rows = "\n".join(
        '    {"key":"%s", "name":"%s", "skin":%d, "hair_style":%d, "hair_color":%d, "armor":Color("%s"), "accent":Color("%s"), "lens":Color("%s"), "hat":Color("%s")},'
        % p for p in NPC_CAST)
    styles = ", ".join('"%s"' % s for s in HAIR_STYLES)
    armors = "\n".join('    {"name":"%s", "color":Color("%s")},' % a for a in ARMOR_COLORS)
    def v2(p):
        return "Vector2(%.2f, %.2f)" % p
    ride_points = "\n".join('    "%s": {%s},' % (f, ", ".join('"%s": %s' % (k, v2(v)) for k, v in pts.items()))
                             for f, pts in RIDE_POINTS.items())
    tints = "\n".join('    %d: Vector2(%.2f, %.2f),' % (c, lo, hi) for c, (lo, hi) in TINTS.items())
    PALETTE_OUT.write_text(f'''extends RefCounted
class_name HashRaceCharacterPalettes
# Generated by tools/generate_character_variants.py. Edit the generator, not this file.

const CLASS_SCALE := {CLASS_SCALE}
const CLASS_REMOVED := {C_REMOVED}
const CLASS_BASE := {C_BASE}
const CLASS_SKIN := {C_SKIN}
const CLASS_HAIR := {C_HAIR}
const CLASS_ACCENT := {C_ACCENT}
const CLASS_ARMOR := {C_ARMOR}
const CLASS_SCOUTER := {C_SCOUTER}
const CLASS_OUTLINE := {C_OUTLINE}
const CLASS_HAT := {C_HAT}
const OUTLINE_COLOR := Color("{'%02x%02x%02x' % OUTLINE_RGB}")
const HAT_DEFAULT := Color("{HAT_DEFAULT}")

const FRAME_SIZE := Vector2i({FRAME_W}, {FRAME_H})
const FRAME_FOOT := Vector2i({FOOT[0]}, {FOOT[1]})
const FACINGS: Array = ["down", "left", "right", "up"]
const POSES := {POSES}

const HAIR_STYLES: Array = [{styles}]
const STYLE_HARD_HAT := {S_HAT}

# Tint windows (dark, light) for colour-driven parts.
const TINTS := {{
{tints}
}}

const SKIN_RAMPS: Array = [
{ramp_list(SKIN_RAMPS)}
]

const HAIR_RAMPS: Array = [
{ramp_list(HAIR_RAMPS)}
]

const ARMOR_COLORS: Array = [
{armors}
]

# Every non-player character, baked into art/characters/npc_cast_atlas.png in
# this order at on-screen size. "key" ties named characters to their entity.
const NPC_CAST: Array = [
{cast_rows}
]
const CAST_CELL := Vector2i({CAST_CELL[0]}, {CAST_CELL[1]})
const CAST_FOOT := Vector2i({CAST_FOOT[0]}, {CAST_FOOT[1]})
const CAST_COLUMNS := {CAST_COLUMNS}
const DISPLAY_ALPHA_CUT := 110

# v0.208 The ride pose (the last column): hip (pinned to the seat), and side
# on the glove's grip and the near boot's sole, in display-cell pixels.
const RIDE_POSE := {RIDE_POSE}
const RIDE_POINTS := {{
{ride_points}
}}
''')


def main() -> None:
    base, masks = build()
    Image.fromarray(base, "RGBA").save(BASE_OUT, optimize=True)
    Image.fromarray(np.concatenate(masks, 0), "RGBA").save(MASK_OUT, optimize=True)
    atlas = build_cast(base, masks)
    Image.fromarray(atlas, "RGBA").save(CAST_OUT, optimize=True)
    write_palettes()
    for old in LEGACY:
        if old.exists():
            old.unlink()
    if "--preview" in sys.argv:
        out = sys.argv[sys.argv.index("--preview") + 1]
        rows = []
        for style in range(len(HAIR_STYLES)):
            look = {"skin": style % 6, "hair_style": style, "hair_color": style % len(HAIR_RAMPS), "armor": "f4f6f7", "accent": "ff6a00", "lens": "39ff75", "hat": "f2c230"}
            col = colourize(base, masks[style], look)
            rows.append(np.concatenate([col[r * FRAME_H:(r + 1) * FRAME_H, 0:FRAME_W] for r in range(4)], 1))
        grid = np.concatenate(rows, 0)
        bg = np.zeros_like(grid)
        bg[...] = (70, 120, 70, 255)
        a = grid[..., 3:4].astype(np.float32) / 255
        comp = (grid[..., :3] * a + bg[..., :3] * (1 - a)).astype(np.uint8)
        Image.fromarray(comp).save(out)
        Image.fromarray(atlas).save(out.replace(".png", "-cast.png"))
    print("wrote", BASE_OUT.name, MASK_OUT.name, CAST_OUT.name, PALETTE_OUT.name)


if __name__ == "__main__":
    main()
