#!/usr/bin/env python3
"""Generate the Hash Race character build assets from the approved player sheet.

Every character in the live game (the player, named rivals, campus staff, the
utility field operator and every street representative) uses one chibi build:
the approved 32-pose player sheet (art/characters/default_player_sheet.png).
This tool splits the 20 runtime frames (idle + 4 walk poses x 4 facings) into
parts, reshapes the hair/headwear inside each frame, cleans the result, and
writes:

  art/characters/character_base_compact.png   800x960
      The approved frames relocated into a compact 5x4 grid of 160x240 cells
      (feet at 80,232), with the soft brown alpha fringe turned into a crisp
      outline so recoloured characters never carry a halo.

  art/characters/character_style_masks.png    800 x 960*STYLES
      One compact mask per hair style, stacked vertically. Per pixel:
      R = part class * 16, G = shade (0-255), A = alpha.
      Classes: 0 removed, 1 keep base colour, 2 skin, 3 hair, 4 suit accent,
      5 armour, 6 scouter lens, 7 outline, 8 hat.

  art/characters/npc_cast_atlas.png
      The supporting cast pre-coloured at the on-screen size (60x90 cells:
      at the default 0.75 camera zoom one texel is one screen pixel), using a
      premultiplied Lanczos downscale and a hard alpha edge. One 300x360 block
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
WALK_ORDER = {
    "down": [1, 3, 2, 4],
    "left": [2, 3, 5, 4],
    "right": [5, 2, 6, 4],
    "up": [1, 4, 3, 5],
}
POSES = 1 + len(WALK_ORDER["down"])
HEAD_FRACTION = 0.40  # top of the figure taken from the idle pose
# The side rows of the source art always lead with the same (near) leg and
# shade both legs alike, so the legs never visibly swap. Each side cycle is
# near leg forward, pass, far leg forward, pass: the far leg is shaded down
# by this factor, alternating which leg it is.
FAR_LEG_SHADE = 0.70
SIDE_FACINGS = ("left", "right")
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

HAIR_STYLES = ["Spiky", "Short Crop", "Long", "Top Bun", "Mohawk", "Buzz Cut", "Ponytail"]
S_SPIKY, S_CROP, S_LONG, S_BUN, S_MOHAWK, S_BUZZ, S_PONY = range(len(HAIR_STYLES))
S_HAT = 7  # retired: hard hats are no longer generated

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
    ("rook", "Rook Calder", 3, S_BUZZ, 1, "3a3f58", "f07a2c", "ffd36e", "f2c230"),
    ("field_operator", "Field Operator", 2, S_SPIKY, 0, "3b4148", "36c6c0", "52e7ff", "f26a1f"),
    ("role0", "Campus Lead", 0, S_CROP, 0, "1e5aa8", "e9b53c", "ffd36e", "e9b53c"),
    ("role1", "Campus Analyst", 4, S_LONG, 2, "7b2d8e", "ff66c4", "bd8cff", HAT_DEFAULT),
    ("role2", "Campus Engineer", 2, S_CROP, 0, "16705a", "39ff75", "39ff75", HAT_DEFAULT),
    ("role3", "Campus Planner", 5, S_LONG, 3, "9b3b31", "ffd36e", "52e7ff", "e6e8eb"),
    ("role4", "Campus Security", 3, S_BUZZ, 0, "344252", "9bb6c4", "ff5c68", HAT_DEFAULT),
    ("role5", "Campus Surveyor", 4, S_PONY, 1, "687b56", "e5a84b", "ffd36e", HAT_DEFAULT),
    ("role6", "Campus Technician", 2, S_MOHAWK, 1, "be4e24", "f4c054", "52e7ff", "f26a1f"),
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
    ("", "Tomas Silva", 3, S_SPIKY, 1, "34507a", "f26a1f", "52e7ff", "f4f6f7"),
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


def _runs(row: np.ndarray, min_width: int = 2):
    xs = np.nonzero(row)[0]
    if len(xs) == 0:
        return []
    out, start, prev = [], xs[0], xs[0]
    for x in xs[1:]:
        if x - prev > 1:
            out.append((start, prev))
            start = x
        prev = x
    out.append((start, prev))
    return [r for r in out if r[1] - r[0] >= min_width]


def leg_masks(cell: np.ndarray, thighs: bool):
    """(smaller-x leg, larger-x leg) pixel masks of a side-view cell, or None.

    Below the crotch the legs are separate runs on each row. With thighs, the
    merged hip region is split along a line from the crotch up to the neck
    column (stride poses only; on passing poses the legs overlap there)."""
    solid = cell[:, :, 3] > 100
    rows = np.nonzero(solid.any(1))[0]
    top, bottom = int(rows[0]), int(rows[-1])
    height = bottom - top
    first = np.zeros(solid.shape, bool)
    second = first.copy()
    y, split_top, top_runs = bottom, None, None
    while y > top + height * 0.5:
        runs = _runs(solid[y])
        if len(runs) >= 2:
            first[y, runs[0][0]:runs[0][1] + 1] = True
            second[y, runs[-1][0]:runs[-1][1] + 1] = True
            split_top, top_runs = y, (runs[0], runs[-1])
        elif split_top is not None:
            break
        y -= 1
    if split_top is None or split_top > bottom - height * 0.06:
        return None
    if thighs:
        crotch_x = (top_runs[0][1] + top_runs[1][0]) / 2.0
        neck_x = np.nonzero(solid[int(top + height * 0.38):int(top + height * 0.46)])[1].mean()
        hip = int(split_top - height * 0.13)
        lo, hi = top_runs[0][0], top_runs[1][1]
        for yy in range(hip, split_top):
            t = (split_top - yy) / max(1, split_top - hip)
            x_split = crotch_x + (neck_x - crotch_x) * t
            xs = np.nonzero(solid[yy, lo:hi + 1])[0] + lo
            first[yy, xs[xs < x_split]] = True
            second[yy, xs[xs >= x_split]] = True
    return first, second


def swap_legs(cell: np.ndarray, facing: str, pose: int) -> np.ndarray:
    """Shade the far leg of side-view walk pose 1..4 so the legs alternate.

    Pose 1 near leg forward, 2 far leg swinging through, 3 far leg forward,
    4 near leg swinging through."""
    if facing not in SIDE_FACINGS or pose == 0:
        return cell
    masks = leg_masks(cell, thighs=pose in (1, 3))
    if masks is None:
        return cell
    front, back = (masks[0], masks[1]) if facing == "left" else (masks[1], masks[0])
    far = back if pose in (1, 4) else front
    far = far & (cell[:, :, 3] > 0) & (cell[:, :, :3].max(2) > 45)  # keep outlines black
    out = cell.copy()
    out[:, :, :3][far] = (out[:, :, :3][far].astype(np.float32) * FAR_LEG_SHADE).astype(np.uint8)
    return out


def compact_frames(sheet: np.ndarray):
    """Yield (facing, pose, cell RGBA 240x160) with feet at FOOT."""
    for facing in FACINGS:
        def crop(idx: int) -> np.ndarray:
            x, y, w, h = FRAME_REGIONS[facing][idx]
            return sheet[y:y + h, x:x + w]
        idle = place_crop(crop(0))
        yield facing, 0, idle
        for pose, idx in enumerate(WALK_ORDER[facing], start=1):
            yield facing, pose, swap_legs(steady_head(place_crop(crop(idx)), idle), facing, pose)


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
# cleanup: one clean pass over every restyled frame
# ---------------------------------------------------------------------------

SHADE_LEVELS = {C_SKIN: 4, C_HAIR: 4, C_ARMOR: 4, C_ACCENT: 3, C_SCOUTER: 3}
SPECK_CLASSES = [C_BASE, C_SKIN, C_HAIR, C_ACCENT, C_ARMOR, C_SCOUTER]
OFFSETS8 = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]


def _shift(a: np.ndarray, dy: int, dx: int, fill=0) -> np.ndarray:
    out = np.full_like(a, fill)
    H, W = a.shape
    ys = slice(max(dy, 0), H + min(dy, 0))
    yd = slice(max(-dy, 0), H + min(-dy, 0))
    xs = slice(max(dx, 0), W + min(dx, 0))
    xd = slice(max(-dx, 0), W + min(-dx, 0))
    out[ys, xs] = a[yd, xd]
    return out


def clean_cell(cls: np.ndarray, shade: np.ndarray, cell: np.ndarray):
    """Pixel-art cleanup: no lone specks, banded shading, a closed outline."""
    cls = cls.copy()
    shade = shade.copy()
    # 0. Leftovers of the original orange/white suit that were never assigned
    #    a colour class would keep their old colours on every recolour.
    h_, s_, v_ = hsv(cell)
    H = cls.shape[0]
    body = (np.arange(H)[:, None] >= H * 0.40) * np.ones((1, cls.shape[1]), bool)
    stray_trim = (cls == C_BASE) & (h_ >= 0.015) & (h_ <= 0.14) & (s_ >= 0.40) & (v_ >= 0.30)
    cls[stray_trim] = C_ACCENT
    shade[stray_trim] = np.clip((v_[stray_trim] - 0.45) / 0.55, 0.0, 1.0)
    stray_suit = (cls == C_BASE) & body & (s_ < 0.22) & (v_ > 0.60)
    cls[stray_suit] = C_ARMOR
    shade[stray_suit] = np.clip((v_[stray_suit] - 0.55) / 0.45, 0.0, 1.0)
    # 1. Lone specks (a pixel with no neighbour of its own colour class) take
    #    the class most of their neighbours have.
    for _ in range(2):
        counts = np.zeros((len(SPECK_CLASSES),) + cls.shape, np.int16)
        for k, c in enumerate(SPECK_CLASSES):
            m = (cls == c).astype(np.int16)
            for dy, dx in OFFSETS8:
                counts[k] += _shift(m, dy, dx)
        same = np.zeros(cls.shape, np.int16)
        for k, c in enumerate(SPECK_CLASSES):
            same[cls == c] = counts[k][cls == c]
        best = np.argmax(counts, axis=0)
        best_n = np.max(counts, axis=0)
        speck = np.isin(cls, SPECK_CLASSES) & (same == 0) & (best_n >= 4)
        if not speck.any():
            break
        cls[speck] = np.array(SPECK_CLASSES, np.uint8)[best[speck]]
    # 2. Banded shading: average within each colour class, then snap to a few
    #    levels so recolours read as clean pixel-art shading.
    for c, levels in SHADE_LEVELS.items():
        m = cls == c
        if not m.any():
            continue
        acc = np.zeros_like(shade)
        cnt = np.zeros_like(shade)
        mf = m.astype(np.float32)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                acc += _shift(shade * mf, dy, dx)
                cnt += _shift(mf, dy, dx)
        smooth = acc / np.maximum(cnt, 1.0)
        q = np.round(smooth * (levels - 1)) / (levels - 1)
        shade[m] = np.clip(q[m] * 0.9 + 0.05, 0.0, 1.0)
    # 3. Crisp silhouette: the outermost pixel ring becomes solid outline (this
    #    replaces the soft brown halo and orange edge specks of the painted
    #    sheet); the next ring in joins it only where it is already dark base.
    filled = cls != C_REMOVED
    ring1 = np.zeros(cls.shape, bool)
    for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        ring1 |= _shift(~filled, dy, dx, True)
    ring1 &= filled
    ring2 = np.zeros(cls.shape, bool)
    for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        ring2 |= _shift(ring1, dy, dx, False)
    ring2 &= filled & ~ring1
    cls[ring1] = C_OUTLINE
    cls[ring2 & (cls == C_BASE)] = C_OUTLINE
    return cls, shade


def clean_base(cell: np.ndarray) -> np.ndarray:
    """The un-recoloured parts (gloves, dark suit panels, emblem) come straight
    from the painted sheet; snap their tones to a small dark palette."""
    out = cell.copy()
    rgbf = out[..., :3].astype(np.float32)
    luma = (0.299 * rgbf[..., 0] + 0.587 * rgbf[..., 1] + 0.114 * rgbf[..., 2]) / 255.0
    levels = np.array([0.07, 0.15, 0.25, 0.38, 0.52], np.float32)
    idx = np.abs(luma[..., None] - levels[None, None, :]).argmin(axis=-1)
    tone = levels[idx]
    cool = np.stack([tone * 0.94, tone * 0.98, tone * 1.06], axis=-1)
    neutral = (np.max(rgbf, axis=-1) - np.min(rgbf, axis=-1)) < 60
    sel = (out[..., 3] > 0) & neutral & (luma < 0.55)
    out[..., :3][sel] = np.clip(cool[sel] * 255.0, 0, 255).astype(np.uint8)
    return out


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
        clean = clean_base(cell)
        oy, ox = row * FRAME_H, pose * FRAME_W
        base[oy:oy + FRAME_H, ox:ox + FRAME_W] = clean
        for style in range(len(HAIR_STYLES)):
            cls, shade = restyle(facing, cell, style)
            cls, shade = clean_cell(cls, shade, cell)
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
