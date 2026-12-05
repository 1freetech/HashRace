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
      5 armour, 6 scouter lens, 7 outline.
      The game recolours parts with the palette ramps below at runtime, so the
      player can combine any skin tone, hair style/colour and suit.

  art/characters/npc_cast_atlas.png
      A compact half-resolution atlas of pre-coloured supporting characters in
      the same build (one 400x480 block per person: 5 poses x 4 facings of
      80x120 cells, feet at (40, 116)).

  scripts/character_palettes.gd
      Generated palette ramps, style names and the NPC cast list shared with
      the runtime builder.

  art/characters/player_gear_layers.png
      Four 1536x1024 PPE layers stacked vertically (see tools/character_ppe.py):
      pack_back, pack_front, glasses, scouter. The game draws each
      one only while that item is equipped.

Since v0.190 the body mask is a workwear segmentation (R = class * 16):
0 removed, 1 keep sheet colour, 2 skin, 3 hair, 4 shirt, 5 pants, 6 eye,
7 outline, 8 hands (gloves or skin), 9 boot, 10 toe cap, 11 sole, 12 ear cup,
13 knee pad. The approved armour sheet is never modified; the scouter lens is
now an optional item, so by default the eye under it is restored.

Run: python3 tools/generate_character_variants.py [--preview out.png]
"""
from __future__ import annotations

import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import character_ppe as PPE  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
GODOT = ROOT / "Godot"
SHEET = GODOT / "art/characters/default_player_sheet.png"
MASK_OUT = GODOT / "art/characters/player_style_masks.png"
GEAR_OUT = GODOT / "art/characters/player_gear_layers.png"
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

HAIR_STYLES = ["Spiky", "Short Crop", "Long", "Top Bun", "Mohawk"]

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
]
ARMOR_COLORS = [
    ("White", "f4f6f7"), ("Graphite", "5a6168"), ("Navy", "34507a"), ("Khaki", "c2ad7e"),
    ("Teal", "3f8f8a"), ("Burgundy", "8a3446"), ("Denim", "5d7fa8"), ("Sand", "e0d3b4"),
]

# Glasses, earmuffs and the scouter are optional gear: only some of the crew
# wear them, so faces and hair stay the star of every model.
GLASSES_WEARERS = {"Theo Lindqvist", "Elena Petrova", "Electrician", "Fab Technician", "Imani Vale"}
EARMUFF_WEARERS = {"Diego Alvarez", "Mining Technician", "Utility Field Operator"}
SHIRTS = {"navy": "2e5b8a", "khaki": "b59a62", "charcoal": "4a4f57", "denim": "4f78a8", "brick": "9c3b2e", "forest": "3d6b45", "hivis": "e8f040", "sand": "d4c49a"}
PANTS = {"charcoal": "3b4048", "khaki": "8f7a4f", "denim": "34507a", "black": "26282c", "brown": "5e4630"}
PACKS = {"olive": "3f5d44", "black": "2b2f36", "navy": "2c3e63", "orange": "e06a1f", "tan": "a88a5a"}
GLOVES = {"leather": "c49a5e", "cut": "8d969e", "rubber": "e86a1a"}
BOOTS = {"none": ("a6a39c", "a6a39c"), "composite": ("6b4428", "2a2b30"), "steel": ("5a3a22", "b9c2cc")}
EAR = {"muffs": "f2a92b"}

# Supporting cast in the player's build: work clothes, backpack, optional gear.
# (name, skin, hair style, hair colour, shirt, pants, pack, gloves, boots, scouter)
NPC_CAST = [
    ("Maya Okafor", 0, 2, 0, "navy", "charcoal", "black", "leather", "steel", False),
    ("Theo Lindqvist", 5, 1, 3, "denim", "khaki", "navy", "cut", "composite", True),
    ("Priya Raman", 2, 3, 0, "forest", "charcoal", "olive", "leather", "composite", False),
    ("Diego Alvarez", 3, 4, 1, "brick", "denim", "black", "leather", "steel", False),
    ("Hana Sato", 4, 2, 0, "charcoal", "black", "tan", "cut", "composite", True),
    ("Kwame Mensah", 1, 1, 0, "khaki", "brown", "olive", "leather", "steel", False),
    ("Elena Petrova", 5, 3, 4, "navy", "denim", "navy", "rubber", "composite", False),
    ("Jamal Brooks", 0, 0, 1, "denim", "charcoal", "black", "leather", "steel", False),
    ("Sofia Reyes", 3, 2, 2, "sand", "khaki", "orange", "cut", "composite", False),
    ("Arjun Mehta", 2, 1, 0, "denim", "charcoal", "black", "leather", "steel", True),
    ("Nia Walker", 1, 3, 6, "charcoal", "denim", "tan", "rubber", "composite", False),
    ("Lukas Weber", 4, 4, 5, "forest", "black", "olive", "leather", "steel", False),
]

# Named crew and campus role NPCs, rendered at full resolution from the player
# model (160x240 cells, feet at 232) with the player's five poses per facing:
# idle + the four-pose walk (contact, passing, contact, passing).
# (name, file stem, skin, hair style, hair colour, shirt, pants, pack, gloves, boots, scouter)
NAMED_CREW = [
    ("Utility Field Operator", "hashrace_field_operator_16frame", 1, 0, 0, "brick", "charcoal", "black", "rubber", "composite", False),
    ("Juno Kade", "juno_kade_12frame", 4, 1, 1, "navy", "denim", "navy", "cut", "composite", True),
    ("Imani Vale", "imani_vale_12frame", 0, 3, 0, "charcoal", "denim", "tan", "leather", "steel", False),
    ("Rook Calder", "rook_calder_12frame", 1, 4, 0, "khaki", "brown", "olive", "leather", "steel", False),
]
# Campus role NPCs in CampusNpcArt order: mining tech, electrician, network
# tech, site supervisor, security, fab tech, food services, event crew.
ROLE_CREW = [
    ("Mining Technician", 2, 0, 1, "navy", "charcoal", "olive", "cut", "steel", False),
    ("Electrician", 3, 1, 0, "denim", "khaki", "black", "rubber", "composite", False),
    ("Network Technician", 5, 2, 2, "charcoal", "black", "navy", "cut", "composite", True),
    ("Site Supervisor", 0, 0, 0, "sand", "khaki", "tan", "leather", "steel", False),
    ("Security Officer", 1, 1, 0, "navy", "black", "black", "leather", "steel", False),
    ("Fab Technician", 4, 3, 5, "forest", "charcoal", "olive", "cut", "composite", False),
    ("Food Services Lead", 3, 2, 6, "brick", "denim", "orange", "leather", "steel", False),
    ("Event Crew", 5, 4, 3, "brick", "charcoal", "black", "leather", "steel", False),
]
CREW_CELL = (160, 240)
ROLE_ATLAS_OUT = GODOT / "art/characters/campus_role_atlas.png"
# Full-resolution front-facing rows (idle + walk) of every NPC_CAST member, for
# negotiation-table portraits: one 800x240 row per person, in NPC_CAST order.
CAST_PORTRAITS_OUT = GODOT / "art/characters/npc_cast_portraits.png"
SPRITES = GODOT / "art/sprites"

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
    cls[edge] = C_OUTLINE
    del alpha_keep, hair_mid
    return cls, shade


_GEO_CACHE: dict = {}


def _gen():
    """This module's helpers for character_ppe (works however it was loaded)."""
    import types
    return types.SimpleNamespace(**globals())


def frame_geometry(sheet: np.ndarray, facing: str, idx: int) -> dict:
    key = (facing, idx)
    if key not in _GEO_CACHE:
        x, y, w, h = FRAME_REGIONS[facing][idx]
        _GEO_CACHE[key] = PPE.geometry(_gen(), facing, sheet[y:y + h, x:x + w])
    return _GEO_CACHE[key]


def body_frame(sheet: np.ndarray, facing: str, idx: int, style: int):
    x, y, w, h = FRAME_REGIONS[facing][idx]
    cell = sheet[y:y + h, x:x + w]
    cls, shade = restyle(facing, cell, style)
    body, bshade = PPE.body_classes(_gen(), facing, cell, cls, shade, frame_geometry(sheet, facing, idx))
    a = cell[..., 3].copy()
    a[cls == C_REMOVED] = 0
    added = (cell[..., 3] == 0) & (cls != C_REMOVED) & (cls != C_BASE)
    a[added] = 255
    a[(cls == C_OUTLINE) & (a < 200)] = 255
    return body, bshade, a


def build_masks():
    sheet = np.array(Image.open(SHEET).convert("RGBA"))
    assert sheet.shape[:2] == (SHEET_H, SHEET_W), sheet.shape
    masks = []
    for style in range(len(HAIR_STYLES)):
        m = np.zeros((SHEET_H, SHEET_W, 4), np.uint8)
        for facing in FACINGS:
            for idx in EFFECTIVE:
                x, y, w, h = FRAME_REGIONS[facing][idx]
                body, bshade, a = body_frame(sheet, facing, idx, style)
                m[y:y + h, x:x + w, 0] = body * 16
                m[y:y + h, x:x + w, 1] = (np.clip(bshade, 0, 1) * 255).astype(np.uint8)
                m[y:y + h, x:x + w, 3] = a
        masks.append(m)
    return sheet, masks


def build_gear(sheet: np.ndarray):
    """One stacked image of the PPE layers (order: PPE.LAYERS)."""
    layers = {name: np.zeros((SHEET_H, SHEET_W, 4), np.uint8) for name in PPE.LAYERS}
    for facing in FACINGS:
        for idx in EFFECTIVE:
            x, y, w, h = FRAME_REGIONS[facing][idx]
            body, _shade, _a = body_frame(sheet, facing, idx, 0)
            cell = sheet[y:y + h, x:x + w]
            for name, layer in PPE.gear_layers(facing, frame_geometry(sheet, facing, idx), body, cell).items():
                layers[name][y:y + h, x:x + w] = layer.encode()
    return [layers[name] for name in PPE.LAYERS]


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


EYE_WHITE = np.array([236, 238, 240], np.float32)
EYE_MID = np.array([70, 72, 80], np.float32)
EYE_DARK = np.array([22, 20, 24], np.float32)
OUTLINE_RGB = (14, 13, 13)
# Material tint windows, shared with the runtime (character_palettes.gd).
BODY_WINDOWS = {"shirt": (0.42, 1.10), "pants": (0.45, 1.15), "knee": (0.60, 1.40), "boot": (0.40, 1.10),
                "toe": (0.45, 1.15), "sole": (0.80, 1.30), "gloves": (0.45, 1.15), "ear": (0.50, 1.10), "lens": (0.45, 1.15)}
KNEE_HEX = "2a2d33"
SOLE_HEX = "1c1a18"
SLOT_WINDOWS = {
    "pack": {PPE.S_MAIN: (0.45, 1.15), PPE.S_TRIM: (0.70, 1.10), PPE.S_DARK: (0.70, 1.60), PPE.S_METAL: (0.60, 1.10)},
    "glasses": {PPE.S_LENS: (0.70, 1.20), PPE.S_DARK: (0.70, 1.60)},
    "scouter": {PPE.S_MAIN: (0.45, 1.15)},
}
FIXED_SLOT_HEX = {("pack", PPE.S_TRIM): "ffb02e", ("pack", PPE.S_DARK): "1d2024", ("pack", PPE.S_METAL): "c9cdd2",
                  ("glasses", PPE.S_LENS): "bfe8ff", ("glasses", PPE.S_DARK): "1c1f24"}
LAYER_ITEM = {"pack_back": "pack", "pack_front": "pack", "glasses": "glasses", "scouter": "scouter"}


def colourize(sheet_px: np.ndarray, mask: np.ndarray, look: dict, gear_layers=None) -> np.ndarray:
    """Python mirror of HashRaceCharacterVariants.build_texture (runtime).

    look: skin, hair (ints); shirt, pants (hex); and gear entries:
    pack, gloves, ear (hex or None), boot/toe (hex), glasses, scouter
    (bool), lens (hex)."""
    out = sheet_px.astype(np.float32).copy()
    cls = mask[..., 0] // 16
    t = mask[..., 1].astype(np.float32) / 255.0
    out[..., 3] = mask[..., 3]
    skin, hair = look["skin"], look["hair"]
    w = BODY_WINDOWS
    mats = {
        PPE.B_SKIN: lambda tt: ramp_color(SKIN_RAMPS[skin][1], tt),
        PPE.B_HAIR: lambda tt: ramp_color(HAIR_RAMPS[hair][1], tt),
        PPE.B_SHIRT: lambda tt: tint_ramp(look["shirt"], tt, *w["shirt"]),
        PPE.B_PANTS: lambda tt: tint_ramp(look["pants"], tt, *w["pants"]),
        PPE.B_KNEE: lambda tt: tint_ramp(KNEE_HEX, tt, *w["knee"]),
        PPE.B_BOOT: lambda tt: tint_ramp(look["boot"], tt, *w["boot"]),
        PPE.B_TOE: lambda tt: tint_ramp(look["toe"], tt, *w["toe"]),
        PPE.B_SOLE: lambda tt: tint_ramp(SOLE_HEX, tt, *w["sole"]),
        PPE.B_HANDS: (lambda tt: tint_ramp(look["gloves"], tt, *w["gloves"])) if look.get("gloves")
        else (lambda tt: ramp_color(SKIN_RAMPS[skin][1], 0.25 + tt * 0.7)),
        PPE.B_EAR: (lambda tt: tint_ramp(look["ear"], tt, *w["ear"])) if look.get("ear")
        else (lambda tt: ramp_color(SKIN_RAMPS[skin][1], 0.15 + tt * 0.55)),
    }
    for c, fn in mats.items():
        m = cls == c
        if m.any():
            out[..., :3][m] = fn(t[m])
    m = cls == PPE.B_EYE
    if m.any():
        # The eye is always restored; a worn scouter is its own gear layer.
        tt = t[m][:, None]
        out[..., :3][m] = np.where(tt > 0.62, EYE_WHITE, np.where(tt > 0.34, EYE_MID, EYE_DARK))
    out[..., :3][cls == PPE.B_OUTLINE] = OUTLINE_RGB
    out[cls == PPE.B_REMOVED] = 0
    if gear_layers is not None:
        for name, layer in zip(PPE.LAYERS, gear_layers):
            item = LAYER_ITEM[name]
            if not look.get(item):
                continue
            slot = layer[..., 0] // 16
            lt = layer[..., 1].astype(np.float32) / 255.0
            la = layer[..., 3]
            behind = name == "pack_back"
            out[slot == PPE.S_HIDE] = 0
            for sl, (lo, hi) in SLOT_WINDOWS[item].items():
                m = slot == sl
                if behind:
                    m &= out[..., 3] < 128
                if not m.any():
                    continue
                worn = look.get("lens", "39ff75") if item == "scouter" else look[item]
                hexs = FIXED_SLOT_HEX.get((item, sl), worn if isinstance(worn, str) else "ffffff")
                col = tint_ramp(hexs, lt[m], lo, hi)
                if sl == PPE.S_LENS:
                    a = la[m][:, None].astype(np.float32) / 255.0
                    out[..., :3][m] = col * a + out[..., :3][m] * (1 - a)
                    out[..., 3][m] = np.maximum(out[..., 3][m], la[m])
                else:
                    out[..., :3][m] = col
                    out[..., 3][m] = 255
            m = slot == PPE.S_OUTLINE
            if behind:
                m &= out[..., 3] < 128
            out[..., :3][m] = OUTLINE_RGB
            out[..., 3][m] = 255
    return np.clip(out, 0, 255).astype(np.uint8)


def cast_look(person) -> dict:
    name, skin, _style, hair, shirt, pants, pack, gloves, boots, scouter = person
    boot, toe = BOOTS[boots]
    return {"skin": skin, "hair": hair, "shirt": SHIRTS[shirt], "pants": PANTS[pants],
            "pack": PACKS[pack], "gloves": GLOVES[gloves],
            "boot": boot, "toe": toe, "glasses": name in GLASSES_WEARERS, "ear": EAR["muffs"] if name in EARMUFF_WEARERS else None, "scouter": scouter, "lens": "52e7ff"}


def frame_offset(w: int, h: int):
    return (FRAME_W - w) // 2, FOOT[1] - h


def cast_block(sheet: np.ndarray, masks, person, gear=None) -> np.ndarray:
    if gear is None:
        gear = build_gear(sheet)
    coloured = colourize(sheet, masks[person[2]], cast_look(person), gear)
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


def crew_sheet(sheet: np.ndarray, masks, gear, person) -> np.ndarray:
    """Full-resolution 5x4 sheet (idle + 4 walk poses x down/left/right/up)."""
    coloured = colourize(sheet, masks[person[2]], cast_look(person), gear)
    cw, ch = CREW_CELL
    out = np.zeros((ch * 4, cw * 5, 4), np.uint8)
    for row, facing in enumerate(FACINGS):
        for col, idx in enumerate(EFFECTIVE):
            x, y, w, h = FRAME_REGIONS[facing][idx]
            ox, oy = frame_offset(w, h)
            out[row * ch + oy:row * ch + oy + h, col * cw + ox:col * cw + ox + w] = coloured[y:y + h, x:x + w]
    return out


def crew_outputs(sheet: np.ndarray, masks, gear):
    named = {}
    for entry in NAMED_CREW:
        name, stem, *look = entry
        named[stem] = crew_sheet(sheet, masks, gear, (name, *look))
    roles = [crew_sheet(sheet, masks, gear, r) for r in ROLE_CREW]
    bh, bw = roles[0].shape[:2]
    atlas = np.zeros((bh * 2, bw * 4, 4), np.uint8)
    for i, block in enumerate(roles):
        r, c = divmod(i, 4)
        atlas[r * bh:(r + 1) * bh, c * bw:(c + 1) * bw] = block
    return named, atlas


def write_palettes() -> None:
    def ramp_list(ramps):
        rows = []
        for name, stops in ramps:
            rows.append('    {"name":"%s", "ramp":[%s]},' % (name, ", ".join('Color("%s")' % s for s in stops)))
        return "\n".join(rows)
    cast_rows = []
    for person in NPC_CAST:
        name, skin, style, hair, shirt, pants, pack, gloves, boots, scouter = person
        cast_rows.append('    {"name":"%s", "skin":%d, "hair_style":%d, "hair_color":%d, "shirt":"%s", "pants":"%s", "pack":"%s", "gloves":"%s", "boots":"%s", "scouter":%s},'
                         % (name, skin, style, hair, shirt, pants, pack, gloves, boots, "true" if scouter else "false"))
    def hex_map(name, d):
        return "const %s: Dictionary = {%s}" % (name, ", ".join('"%s":Color("%s")' % (k, v) for k, v in d.items()))
    boots_map = "const BOOT_COLORS: Dictionary = {%s}" % ", ".join('"%s":[Color("%s"), Color("%s")]' % (k, a, b) for k, (a, b) in BOOTS.items())
    def win_map(name, d):
        return "const %s: Dictionary = {%s}" % (name, ", ".join('"%s":Vector2(%.2f, %.2f)' % (k, a, b) for k, (a, b) in d.items()))
    text = f'''extends RefCounted
class_name HashRaceCharacterPalettes
# Generated by tools/generate_character_variants.py. Edit the generator, not this file.

# Workwear body mask classes (R = class * 16).
const CLASS_REMOVED := 0
const CLASS_BASE := 1
const CLASS_SKIN := 2
const CLASS_HAIR := 3
const CLASS_SHIRT := 4
const CLASS_PANTS := 5
const CLASS_EYE := 6
const CLASS_OUTLINE := 7
const CLASS_HANDS := 8
const CLASS_BOOT := 9
const CLASS_TOE := 10
const CLASS_SOLE := 11
const CLASS_EAR := 12
const CLASS_KNEE := 13
const OUTLINE_COLOR := Color("0e0d0d")
const EYE_WHITE := Color8(236, 238, 240)
const EYE_MID := Color8(70, 72, 80)
const EYE_DARK := Color8(22, 20, 24)
const KNEE_COLOR := Color("{KNEE_HEX}")
const SOLE_COLOR := Color("{SOLE_HEX}")

# PPE gear layers in art/characters/player_gear_layers.png, in this order.
const GEAR_LAYERS: Array = {PPE.LAYERS!r}
const SLOT_HIDE := {PPE.S_HIDE}
const SLOT_MAIN := {PPE.S_MAIN}
const SLOT_TRIM := {PPE.S_TRIM}
const SLOT_DARK := {PPE.S_DARK}
const SLOT_LENS := {PPE.S_LENS}
const SLOT_METAL := {PPE.S_METAL}
const SLOT_OUTLINE := {PPE.S_OUTLINE}
{win_map("BODY_WINDOWS", BODY_WINDOWS)}
const SLOT_WINDOWS: Dictionary = {{{", ".join('"%s":{%s}' % (item, ", ".join("%d:Vector2(%.2f, %.2f)" % (sl, a, b) for sl, (a, b) in d.items())) for item, d in SLOT_WINDOWS.items())}}}
const FIXED_SLOT_COLORS: Dictionary = {{{", ".join('"%s:%d":Color("%s")' % (item, sl, hx) for (item, sl), hx in FIXED_SLOT_HEX.items())}}}

{hex_map("SHIRT_COLORS", SHIRTS)}
{hex_map("PANTS_COLORS", PANTS)}
{hex_map("PACK_COLORS", PACKS)}
{hex_map("GLOVE_COLORS", GLOVES)}
{boots_map}
const EARMUFF_COLOR := Color("{EAR["muffs"]}")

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

# Supporting cast baked into art/characters/npc_cast_atlas.png in this order,
# each in work clothes with a backpack; glasses, earmuffs and scouters are optional.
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
    gear = build_gear(sheet)
    Image.fromarray(np.concatenate(gear, 0), "RGBA").save(GEAR_OUT, optimize=True)
    blocks = [cast_block(sheet, masks, p, gear) for p in NPC_CAST]
    cols = 4
    rows = (len(blocks) + cols - 1) // cols
    bh, bw = blocks[0].shape[:2]
    atlas = np.zeros((bh * rows, bw * cols, 4), np.uint8)
    for i, b in enumerate(blocks):
        r, c = divmod(i, cols)
        atlas[r * bh:(r + 1) * bh, c * bw:(c + 1) * bw] = b
    Image.fromarray(atlas, "RGBA").save(CAST_OUT, optimize=True)
    named, roles = crew_outputs(sheet, masks, gear)
    for stem, img in named.items():
        Image.fromarray(img, "RGBA").save(SPRITES / f"{stem}.png", optimize=True)
    Image.fromarray(roles, "RGBA").save(ROLE_ATLAS_OUT, optimize=True)
    portraits = np.concatenate([crew_sheet(sheet, masks, gear, p)[:CREW_CELL[1]] for p in NPC_CAST], 0)
    Image.fromarray(portraits, "RGBA").save(CAST_PORTRAITS_OUT, optimize=True)
    write_palettes()
    if "--preview" in sys.argv:
        out = sys.argv[sys.argv.index("--preview") + 1]
        tiles = []
        for style in range(len(HAIR_STYLES)):
            col = colourize(sheet, masks[style], cast_look(NPC_CAST[style]) | {"skin": style % 6, "hair": style % len(HAIR_RAMPS)}, gear)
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
    print("wrote", MASK_OUT.name, GEAR_OUT.name, CAST_OUT.name, PALETTE_OUT.name)


if __name__ == "__main__":
    main()
