#!/usr/bin/env python3
"""Generate the Hash Race character-variant assets from the approved player sheet.

The approved 32-pose player sheet (art/characters/default_player_sheet.png) is
the single source of the chibi build. This tool splits every runtime frame
(5 poses x 4 facings) into parts, reshapes the hair into several styles inside
the original frame boxes, and writes:

  art/characters/player_style_masks.png
      One 1536x1024 mask per hair style stacked vertically (1536 x 1024*N).
      Per pixel: R = part class * 32, G = shade (0-255), A = alpha.
      Classes: 0 removed, 1 keep sheet colour, 2 skin, 3 hair, 4 suit accent,
      5 armour, 6 scouter lens, 7 outline. B = 255 marks armour on the legs
      (the undersuit), which outfits may colour separately from the plates.
      The game recolours parts with the palette ramps below at runtime, so the
      player can combine any skin tone, hair style/colour and suit.

  art/characters/npc_cast_atlas.png
      A compact half-resolution atlas of pre-coloured supporting characters in
      the same build (one 400x480 block per person: 5 poses x 4 facings of
      80x120 cells, feet at (40, 116)).

  scripts/character_palettes.gd
      Generated palette ramps, style names and the NPC cast list shared with
      the runtime builder.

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
MASK_OUT = GODOT / "art/characters/player_style_masks.png"
CAST_OUT = GODOT / "art/characters/npc_cast_atlas.png"
PALETTE_OUT = GODOT / "scripts/character_palettes.gd"

SHEET_W, SHEET_H = 1536, 1024
FRAME_W, FRAME_H = 160, 240
FOOT = (80, 232)
FACINGS = ["down", "left", "right", "up"]
EFFECTIVE = [0, 1, 3, 5, 7]
FRAME_REGIONS = {
    "down": [(58, 41, 125, 216), (250, 40, 125, 219), (434, 41, 125, 217), (618, 40, 124, 218), (803, 41, 124, 217), (983, 40, 125, 218), (1167, 40, 124, 219), (1354, 40, 124, 218)],
    "left": [(60, 273, 131, 221), (251, 273, 128, 221), (436, 273, 131, 221), (618, 273, 135, 221), (803, 274, 131, 221), (988, 273, 130, 221), (1170, 274, 133, 220), (1354, 274, 128, 220)],
    "right": [(54, 511, 132, 225), (246, 511, 133, 225), (432, 511, 133, 225), (614, 511, 133, 225), (802, 511, 134, 225), (985, 511, 137, 225), (1161, 511, 142, 225), (1355, 511, 133, 225)],
    "up": [(56, 745, 131, 222), (245, 745, 130, 225), (431, 745, 128, 225), (614, 745, 130, 225), (798, 745, 129, 225), (979, 745, 131, 225), (1163, 745, 133, 225), (1354, 745, 130, 222)],
}

C_REMOVED, C_BASE, C_SKIN, C_HAIR, C_ACCENT, C_ARMOR, C_SCOUTER, C_OUTLINE = range(8)

# Shade windows: the sheet value range each recolourable class spans.
SHADE_WINDOWS = {C_SKIN: (0.20, 0.80), C_HAIR: (0.03, 0.34), C_ACCENT: (0.45, 1.0), C_ARMOR: (0.55, 1.0), C_SCOUTER: (0.25, 1.0)}

HAIR_STYLES = ["Spiky", "Short Crop", "Long", "Top Bun", "Mohawk", "Afro", "Hard Hat"]
STYLE_AFRO = 5
STYLE_HARD_HAT = 6
# Armour below this fraction of the frame height is the undersuit (legs).
UNDERSUIT_FROM = 0.665

# Five-step ramps, darkest to lightest.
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
    ("Safety Yellow", ["6b4a0a", "a8770f", "d9a21c", "f2c230", "ffe27a"]),
    ("Safety Orange", ["6a2508", "a8420f", "d9631c", "f28a30", "ffb877"]),
]
ARMOR_COLORS = [
    ("White", "f4f6f7"), ("Graphite", "5a6168"), ("Navy", "34507a"), ("Khaki", "c2ad7e"),
    ("Teal", "3f8f8a"), ("Burgundy", "8a3446"), ("Denim", "5d7fa8"), ("Sand", "e0d3b4"),
]

# Supporting cast in the player's build. (name, skin, hair style, hair colour,
# armour colour index, accent hex, lens hex[, undersuit hex])
NPC_CAST = [
    ("Maya Okafor", 0, 2, 0, 2, "f2c230", "52e7ff"),
    ("Theo Lindqvist", 5, 1, 3, 1, "4b7cff", "52e7ff"),
    ("Priya Raman", 2, 3, 0, 4, "ff66c4", "ffd36e"),
    ("Diego Alvarez", 3, 4, 1, 0, "ff5c68", "39ff75"),
    ("Hana Sato", 4, 2, 0, 5, "bd8cff", "bd8cff"),
    ("Kwame Mensah", 1, 1, 0, 3, "39ff75", "39ff75"),
    ("Elena Petrova", 5, 3, 4, 6, "52e7ff", "52e7ff"),
    ("Jamal Brooks", 0, 0, 1, 1, "ff8d28", "ff8d28"),
    ("Sofia Reyes", 3, 2, 2, 7, "3fb6a0", "ffd36e"),
    ("Arjun Mehta", 2, 1, 0, 2, "ffd36e", "52e7ff"),
    ("Nia Walker", 1, 3, 6, 0, "ff66c4", "ff66c4"),
    ("Lukas Weber", 4, 4, 5, 1, "39ff75", "39ff75"),
    # Spin-offs from the campus concept art: the hard-hat site crew, the R&D
    # lead, the recovery-centre medic and the Afro'd operator's crewmates.
    ("Rex Okoro", 1, 6, 7, 0, "ff8d28", "39ff75", "1d2230"),
    ("Dana Cruz", 3, 6, 7, 1, "f2c230", "52e7ff", "1d2230"),
    ("Ivo Marsh", 4, 6, 8, 0, "ff6a00", "39ff75", "283040"),
    ("Dr. Ada Quinn", 5, 1, 4, 0, "52e7ff", "52e7ff"),
    ("Medic Tomas Reyes", 2, 1, 1, 0, "ff3b3b", "ff5c68", "f4f6f7"),
    ("Zuri Adeyemi", 0, 5, 0, 0, "ff6a00", "39ff75", "1d2230"),
    ("Kofi Asante", 1, 5, 1, 1, "39ff75", "39ff75", "121418"),
]

CAST_CELL = (80, 120)
CAST_FOOT = (40, 116)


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


def components(mask: np.ndarray, seeds: np.ndarray) -> np.ndarray:
    """Pixels of mask 4-connected to any seed pixel."""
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
    skin = opaque & head & (h_ >= 0.025) & (h_ <= 0.115) & (s_ >= 0.30) & (s_ < 0.78) & (v_ >= 0.18) & (v_ <= 0.82)
    scouter = opaque & head & (h_ >= 0.22) & (h_ <= 0.48) & (s_ >= 0.45) & (v_ >= 0.28)
    white = opaque & (s_ < 0.16) & (v_ > 0.58)
    headphones = white & (yy < H * 0.42)
    armor = white & ~headphones
    dark = opaque & head & (s_ < 0.40) & (v_ < 0.36)
    # Hair is the dark mass connected to the top rows of the head; this keeps
    # eyes and brows (enclosed by skin) out of the hair class.
    top_rows = np.zeros_like(dark)
    top_rows[: int(H * 0.12)] = True
    hair = components(dark, top_rows)
    outline = opaque & (v_ < 0.03)
    hair &= ~outline
    cls[accent] = C_ACCENT
    cls[armor] = C_ARMOR
    cls[skin] = C_SKIN
    cls[scouter] = C_SCOUTER
    cls[hair] = C_HAIR
    # Soft fringe pixels inherit the class of an adjacent opaque pixel.
    fringe = (alpha > 0) & ~opaque
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1)):
        shifted = np.roll(np.roll(cls, dy, 0), dx, 1)
        take = fringe & (cls == C_BASE) & np.isin(shifted, [C_SKIN, C_HAIR, C_ACCENT, C_ARMOR])
        cls[take] = shifted[take]
    shade = np.zeros((H, W), np.float32)
    for c, (lo, hi) in SHADE_WINDOWS.items():
        m = cls == c
        shade[m] = np.clip((v_[m] - lo) / (hi - lo), 0, 1)
    return cls, shade, dict(skin=skin, hair=hair, headphones=headphones, scouter=scouter, opaque=opaque, v=v_)


def head_geometry(facing: str, parts: dict, shape):
    H, W = shape
    ys, xs = np.nonzero(parts["headphones"])
    skin_y, skin_x = np.nonzero(parts["skin"])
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


def restyle(facing: str, cell: np.ndarray, style: int):
    cls, shade, parts = classify(cell)
    if style == 0:
        return cls, shade
    H, W = cls.shape
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    cx, ear_y, rx, face_side = head_geometry(facing, parts, (H, W))
    cy = ear_y - rx * 0.18
    ry = rx * (0.96 if style != 4 else 0.92)
    capx = rx + 3.0
    in_cap = ((xx - cx) / capx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0
    lower_head = (yy >= cy) & (((xx - cx) / (rx + 4.0)) ** 2 + ((yy - cy) / (rx * 1.05)) ** 2 <= 1.0)
    keep_zone = in_cap | lower_head
    if style == 4:
        band = np.abs(xx - cx) <= (rx * 0.30 if facing in ("down", "up") else rx * 0.55)
        keep_zone |= band & (yy < cy - ry * 0.35)
    afro_r = rx * 1.30
    afro_cx = cx + face_side * -rx * 0.06
    afro_cy = cy - rx * 0.28
    afro_ang = np.arctan2(yy - afro_cy, xx - afro_cx)
    afro_edge = afro_r * (1.0 + 0.07 * np.sin(afro_ang * 9.0) + 0.03 * np.sin(afro_ang * 23.0 + 1.3))
    afro_shape = (np.sqrt((xx - afro_cx) ** 2 + (yy - afro_cy) ** 2) <= afro_edge) & (yy < ear_y + rx * 0.10)
    if style == STYLE_AFRO:
        keep_zone = afro_shape | (lower_head & (yy >= ear_y - rx * 0.05))
    if style == STYLE_HARD_HAT:
        keep_zone = lower_head | in_cap
    protected = np.isin(cls, [C_SKIN, C_SCOUTER]) | parts["headphones"]
    head_zone = yy < ear_y + 2
    remove = head_zone & ~keep_zone & ~protected & (cls != C_REMOVED)
    if face_side != 0:
        # Side views: clear the original spikes trailing behind the skull
        # below ear level without touching the collar or shoulder armour.
        back = -face_side
        trailing = (yy < ear_y + rx * 0.75) & (back * (xx - cx) > rx + 3.0)
        remove |= trailing & ~protected & ~np.isin(cls, [C_ARMOR, C_ACCENT, C_REMOVED])
    cls[remove] = C_REMOVED
    shade[remove] = 0
    alpha_keep = np.ones((H, W), bool)

    hair_mid = 0.40
    if style == 4 and facing in ("down", "up"):
        # Shaved sides: the cap outside the crest becomes short stubble.
        sides = (cls == C_HAIR) & in_cap & (np.abs(xx - cx) > rx * 0.32) & (yy < cy + 2)
        # Close-cropped dark fade rather than bare scalp.
        shade[sides] = np.clip(shade[sides] * 0.35 + 0.05, 0, 1)

    added = np.zeros((H, W), bool)
    if style in (STYLE_AFRO, STYLE_HARD_HAT):
        # Both replace the whole crown: clear the original spikes above the
        # ears, then paint the new silhouette.
        crown = head_zone & (cls == C_HAIR) & ~protected
        if face_side != 0:
            crown |= head_zone & (cls == C_OUTLINE) & (yy < cy) & ~protected
        cls[crown] = C_REMOVED
        shade[crown] = 0
        old_top = (cell[..., 3] > 0) & (yy < cy - ry * 0.2) & ~protected & ~np.isin(cls, [C_SKIN, C_SCOUTER])
        cls[old_top] = C_REMOVED
        shade[old_top] = 0
    if style == STYLE_AFRO:
        # A round, curly puff: a bumpy-edged disc set a little above the ears,
        # lit from the upper left with a curl texture of tight clumps.
        R = afro_r
        acx, acy = afro_cx, afro_cy
        puff = afro_shape.copy()
        if facing == "down":
            # Leave the face clear: the hairline sits above the brows.
            face = ((xx - cx) / (rx * 0.80)) ** 2 + ((yy - (cy + rx * 0.50)) / (rx * 0.72)) ** 2 <= 1.0
            puff &= ~face
        elif face_side != 0:
            face = (face_side * (xx - cx) > -rx * 0.05) & (yy > cy + rx * 0.02)
            puff &= ~face
        paint = puff & ~np.isin(cls, [C_SKIN, C_SCOUTER]) & ~parts["headphones"]
        added |= paint
        lit = 0.46 - ((xx - acx) * 0.55 + (yy - acy) * 0.80) / (R * 2.4)
        # Curl clumps: a jittered grid of small round tufts, each lit on its
        # upper-left and shadowed where it tucks under its neighbours.
        cs = 9.0
        gx, gy = np.floor(xx / cs), np.floor(yy / cs)
        best = np.full((H, W), 1e9, np.float32)
        rel_x = np.zeros((H, W), np.float32)
        rel_y = np.zeros((H, W), np.float32)
        for oy in (-1, 0, 1):
            for ox in (-1, 0, 1):
                nx_, ny_ = gx + ox, gy + oy
                jx = (np.sin(nx_ * 12.9898 + ny_ * 78.233) * 43758.5453) % 1.0
                jy = (np.sin(nx_ * 39.346 + ny_ * 11.135) * 24634.6345) % 1.0
                ccx = (nx_ + 0.25 + 0.5 * jx) * cs
                ccy = (ny_ + 0.25 + 0.5 * jy) * cs
                d = np.sqrt((xx - ccx) ** 2 + (yy - ccy) ** 2)
                closer = d < best
                best = np.where(closer, d, best)
                rel_x = np.where(closer, xx - ccx, rel_x)
                rel_y = np.where(closer, yy - ccy, rel_y)
        tuft = -(rel_x * 0.6 + rel_y * 0.8) / (cs * 0.6)
        curls = 0.14 * np.clip(tuft, -1, 1) - 0.10 * np.clip(best / (cs * 0.75) - 0.6, 0, 1)
        shade[paint] = np.clip(lit + curls, 0.03, 0.85)[paint]
    if style == STYLE_HARD_HAT:
        # Site hard hat: a domed shell with a centre ridge and a short brim,
        # coloured by the hair ramp (Safety Yellow / Orange for the crew).
        R = rx * 1.06
        hcx = cx
        hcy = cy + rx * 0.02
        dome = (((xx - hcx) / (R + 2.0)) ** 2 + ((yy - hcy) / (R * 0.92)) ** 2 <= 1.0) & (yy <= hcy + 2)
        brim_y0, brim_y1 = hcy - 1, hcy + max(9.0, rx * 0.26)
        if facing in ("down", "up"):
            brim = (yy >= brim_y0) & (yy <= brim_y1) & (np.abs(xx - hcx) <= R + 6.0)
        else:
            # Peak juts forward over the face; the back brim is short.
            reach = R + rx * 0.30
            lo, hi = (hcx - R - 2.0, hcx + reach) if face_side > 0 else (hcx - reach, hcx + R + 2.0)
            brim = (yy >= brim_y0) & (yy <= brim_y1) & (xx >= lo) & (xx <= hi)
            brim &= (yy <= brim_y0 + 4) | (face_side * (xx - hcx) > R * 0.2)
        shell = dome | brim
        paint = shell & ~np.isin(cls, [C_SCOUTER]) & ~(parts["headphones"] & ~dome)
        added |= paint
        lit = 0.62 - ((xx - hcx) * 0.50 + (yy - hcy) * 0.85) / (R * 2.2)
        ridge = (np.abs(xx - hcx) <= max(2.0, rx * 0.07)) & dome & (facing != "left") & (facing != "right")
        lit = np.where(ridge, lit + 0.22, lit)
        lit = np.where(brim, 0.30 + 0.0 * lit, lit)
        shade[paint] = np.clip(lit, 0.10, 0.95)[paint]
        # Hair still showing below the hat keeps the sheet's own black, so it
        # never takes on the helmet colour.
        under = (cls == C_HAIR) & ~paint
        cls[under] = C_BASE
    if style == 2:
        length = rx * 1.55
        wobble = 3.0 * np.sin(xx * 0.45)
        if facing == "down":
            curtain = (yy >= cy) & (yy <= cy + length + wobble) & (
                ((xx >= cx - rx - 6) & (xx <= cx - rx * 0.55)) | ((xx >= cx + rx * 0.55) & (xx <= cx + rx + 6)))
            paint = curtain & ~np.isin(cls, [C_SKIN, C_SCOUTER]) & ~parts["headphones"]
        elif facing == "up":
            curtain = (yy >= cy) & (yy <= cy + length + wobble) & (np.abs(xx - cx) <= rx + 4)
            paint = curtain & ~parts["headphones"]
        else:
            back = -face_side
            lo, hi = sorted([cx + back * rx * 0.30, cx + back * (rx + 6)])
            curtain = (yy >= cy) & (yy <= cy + length + wobble) & (xx >= lo) & (xx <= hi)
            paint = curtain & ~np.isin(cls, [C_SKIN, C_SCOUTER]) & ~parts["headphones"]
        added |= paint
    if style == 3:
        r = rx * 0.46
        bx = cx + (-face_side) * rx * 0.55
        by = cy - ry - r * 0.25
        bun = ((xx - bx) ** 2 + (yy - by) ** 2) <= r * r
        added |= bun & (cls == C_REMOVED) | (bun & (cls == C_BASE) & (yy < cy))
        lit = np.clip(0.42 - ((xx - bx) * 0.6 + (yy - by) * 0.8) / (r * 2.6), 0.08, 0.72)
        shade[bun] = lit[bun]
    if added.any():
        cls[added] = C_HAIR
        if style == 2:
            strands = 0.50 + 0.07 * np.sin(xx * 0.55 + yy * 0.05) - 0.28 * np.clip((yy - cy) / (rx * 1.6), 0, 1) \
                + 0.10 * (np.abs(xx - cx) < rx * 0.9)
            shade[added] = np.clip(strands[added], 0.05, 0.9)
    # Re-outline the new hair silhouette.
    filled = cls != C_REMOVED
    filled &= cell[..., 3] > 0 if False else filled
    filled_any = (cls != C_REMOVED) & ((cell[..., 3] > 0) | added | (cls == C_HAIR))
    border = np.zeros((H, W), bool)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nb = np.roll(np.roll(filled_any, dy, 0), dx, 1)
        border |= ~nb
    edge = filled_any & border & (cls == C_HAIR)
    if style in (STYLE_AFRO, STYLE_HARD_HAT):
        # The sheet's own line weight is about three pixels; match it so the
        # new silhouettes do not look pasted on.
        for step in (2, 3):
            for dy, dx in ((step, 0), (-step, 0), (0, step), (0, -step)):
                nb = np.roll(np.roll(filled_any, dy, 0), dx, 1)
                edge |= filled_any & ~nb & (cls == C_HAIR)
    cls[edge] = C_OUTLINE
    del alpha_keep, hair_mid
    return cls, shade


def build_masks():
    sheet = np.array(Image.open(SHEET).convert("RGBA"))
    assert sheet.shape[:2] == (SHEET_H, SHEET_W), sheet.shape
    masks = []
    for style in range(len(HAIR_STYLES)):
        m = np.zeros((SHEET_H, SHEET_W, 4), np.uint8)
        for facing in FACINGS:
            for idx in EFFECTIVE:
                x, y, w, h = FRAME_REGIONS[facing][idx]
                cell = sheet[y:y + h, x:x + w]
                cls, shade = restyle(facing, cell, style)
                a = cell[..., 3].copy()
                a[cls == C_REMOVED] = 0
                added = (cell[..., 3] == 0) & (cls != C_REMOVED) & (cls != C_BASE)
                a[added] = 255
                a[(cls == C_OUTLINE) & (a < 200)] = 255
                m[y:y + h, x:x + w, 0] = cls * 32
                m[y:y + h, x:x + w, 1] = (shade * 255).astype(np.uint8)
                legs = (cls == C_ARMOR) & (np.arange(h)[:, None] >= h * UNDERSUIT_FROM)
                m[y:y + h, x:x + w, 2] = np.where(legs, 255, 0).astype(np.uint8)
                m[y:y + h, x:x + w, 3] = a
        masks.append(m)
    return sheet, masks


def ramp_color(stops: list[str], t: np.ndarray) -> np.ndarray:
    pts = np.stack([rgb(s) for s in stops])
    f = np.clip(t, 0, 1) * (len(stops) - 1)
    i = np.clip(np.floor(f).astype(int), 0, len(stops) - 2)
    k = (f - i)[..., None]
    return pts[i] * (1 - k) + pts[i + 1] * k


def tint_ramp(base_hex: str, t: np.ndarray, lo: float = 0.45, hi: float = 1.12) -> np.ndarray:
    base = rgb(base_hex)
    f = (lo + (hi - lo) * np.clip(t, 0, 1))[..., None]
    out = np.where(f <= 1.0, base * f, base + (255 - base) * (f - 1.0))
    return np.clip(out, 0, 255)


def colourize(sheet_px: np.ndarray, mask: np.ndarray, skin: int, hair: int, armor_hex: str, accent_hex: str, lens_hex: str, undersuit_hex: str | None = None) -> np.ndarray:
    """Python mirror of HashRaceCharacterVariants.colourize (runtime)."""
    out = sheet_px.astype(np.float32).copy()
    cls = mask[..., 0] // 32
    t = mask[..., 1].astype(np.float32) / 255.0
    out[..., 3] = mask[..., 3]
    for c, fn in (
        (C_SKIN, lambda tt: ramp_color(SKIN_RAMPS[skin][1], tt)),
        (C_HAIR, lambda tt: ramp_color(HAIR_RAMPS[hair][1], tt)),
        (C_ARMOR, lambda tt: tint_ramp(armor_hex, tt, 0.62, 1.04)),
        (C_ACCENT, lambda tt: tint_ramp(accent_hex, tt, 0.55, 1.10)),
        (C_SCOUTER, lambda tt: tint_ramp(lens_hex, tt, 0.45, 1.15)),
    ):
        m = cls == c
        if m.any():
            out[..., :3][m] = fn(t[m])
    if undersuit_hex:
        legs = (cls == C_ARMOR) & (mask[..., 2] > 127)
        if legs.any():
            out[..., :3][legs] = tint_ramp(undersuit_hex, t[legs], 0.62, 1.04)
    out[..., :3][cls == C_OUTLINE] = (14, 13, 13)
    out[cls == C_REMOVED] = 0
    return np.clip(out, 0, 255).astype(np.uint8)


def frame_offset(w: int, h: int):
    return (FRAME_W - w) // 2, FOOT[1] - h


def cast_block(sheet: np.ndarray, masks, person) -> np.ndarray:
    _, skin, style, hair, armor_i, accent, lens = person[:7]
    undersuit = person[7] if len(person) > 7 else None
    coloured = colourize(sheet, masks[style], skin, hair, ARMOR_COLORS[armor_i][1], accent, lens, undersuit)
    cw, ch = CAST_CELL
    block = np.zeros((ch * 4, cw * 5, 4), np.uint8)
    for row, facing in enumerate(FACINGS):
        for col, idx in enumerate(EFFECTIVE):
            x, y, w, h = FRAME_REGIONS[facing][idx]
            frame = np.zeros((FRAME_H, FRAME_W, 4), np.uint8)
            ox, oy = frame_offset(w, h)
            frame[oy:oy + h, ox:ox + w] = coloured[y:y + h, x:x + w]
            # Premultiplied downscale so transparent pixels never bleed colour.
            f = frame.astype(np.float32)
            f[..., :3] *= f[..., 3:4] / 255.0
            img = Image.fromarray(f.astype(np.uint8), "RGBA").resize((cw, ch), Image.LANCZOS)
            g = np.array(img).astype(np.float32)
            a = g[..., 3:4]
            g[..., :3] = np.where(a > 0, g[..., :3] * 255.0 / np.maximum(a, 1), 0)
            block[row * ch:(row + 1) * ch, col * cw:(col + 1) * cw] = np.clip(g, 0, 255).astype(np.uint8)
    return block


def write_palettes() -> None:
    def ramp_list(ramps):
        rows = []
        for name, stops in ramps:
            rows.append('    {"name":"%s", "ramp":[%s]},' % (name, ", ".join('Color("%s")' % s for s in stops)))
        return "\n".join(rows)
    cast_rows = []
    for person in NPC_CAST:
        name, skin, style, hair, armor_i, accent, lens = person[:7]
        undersuit = person[7] if len(person) > 7 else ARMOR_COLORS[armor_i][1]
        cast_rows.append('    {"name":"%s", "skin":%d, "hair_style":%d, "hair_color":%d, "armor":%d, "accent":Color("%s"), "lens":Color("%s"), "undersuit":Color("%s")},'
                         % (name, skin, style, hair, armor_i, accent, lens, undersuit))
    text = f'''extends RefCounted
class_name HashRaceCharacterPalettes
# Generated by tools/generate_character_variants.py. Edit the generator, not this file.

const CLASS_REMOVED := 0
const CLASS_BASE := 1
const CLASS_SKIN := 2
const CLASS_HAIR := 3
const CLASS_ACCENT := 4
const CLASS_ARMOR := 5
const CLASS_SCOUTER := 6
const CLASS_OUTLINE := 7
const OUTLINE_COLOR := Color("0e0d0d")

const HAIR_STYLES: Array = {HAIR_STYLES!r}

const SKIN_RAMPS: Array = [
{ramp_list(SKIN_RAMPS)}
]

const HAIR_RAMPS: Array = [
{ramp_list(HAIR_RAMPS)}
]

const ARMOR_COLORS: Array = [
{chr(10).join('    {"name":"%s", "color":Color("%s")},' % (n, c) for n, c in ARMOR_COLORS)}
]

# Supporting cast baked into art/characters/npc_cast_atlas.png in this order.
const NPC_CAST: Array = [
{chr(10).join(cast_rows)}
]
const CAST_CELL := Vector2i({CAST_CELL[0]}, {CAST_CELL[1]})
const CAST_FOOT := Vector2i({CAST_FOOT[0]}, {CAST_FOOT[1]})
const CAST_COLUMNS := 4
'''
    text = text.replace("['", '["').replace("']", '"]').replace("', '", '", "')
    PALETTE_OUT.write_text(text)


def main() -> None:
    sheet, masks = build_masks()
    stack = np.concatenate(masks, 0)
    Image.fromarray(stack, "RGBA").save(MASK_OUT, optimize=True)
    blocks = [cast_block(sheet, masks, p) for p in NPC_CAST]
    cols = 4
    rows = (len(blocks) + cols - 1) // cols
    bh, bw = blocks[0].shape[:2]
    atlas = np.zeros((bh * rows, bw * cols, 4), np.uint8)
    for i, b in enumerate(blocks):
        r, c = divmod(i, cols)
        atlas[r * bh:(r + 1) * bh, c * bw:(c + 1) * bw] = b
    Image.fromarray(atlas, "RGBA").save(CAST_OUT, optimize=True)
    write_palettes()
    if "--preview" in sys.argv:
        out = sys.argv[sys.argv.index("--preview") + 1]
        tiles = []
        for style in range(len(HAIR_STYLES)):
            col = colourize(sheet, masks[style], style % 6, style % len(HAIR_RAMPS), ARMOR_COLORS[0][1], "ff6a00", "39ff75")
            row = []
            for facing in FACINGS:
                x, y, w, h = FRAME_REGIONS[facing][0]
                frame = np.zeros((FRAME_H, FRAME_W, 4), np.uint8)
                ox, oy = frame_offset(w, h)
                frame[oy:oy + h, ox:ox + w] = col[y:y + h, x:x + w]
                row.append(frame)
            tiles.append(np.concatenate(row, 1))
        grid = np.concatenate(tiles, 0)
        bg = np.zeros_like(grid)
        bg[...] = (70, 120, 70, 255)
        a = grid[..., 3:4].astype(np.float32) / 255
        comp = (grid[..., :3] * a + bg[..., :3] * (1 - a)).astype(np.uint8)
        Image.fromarray(comp).resize((comp.shape[1] * 2, comp.shape[0] * 2), Image.NEAREST).save(out)
        Image.fromarray(atlas).save(out.replace(".png", "-cast.png"))
    print("wrote", MASK_OUT.name, CAST_OUT.name, PALETTE_OUT.name)


if __name__ == "__main__":
    main()
