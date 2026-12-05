"""Workwear + PPE layers for the Hash Race chibi build.

Used by tools/generate_character_variants.py. Two outputs per runtime frame:

1. A workwear body mask. The approved armour sheet is re-segmented by anatomy
   (head, shirt, pants, hands, knee pads, boots, toe caps, soles, ear cups) so
   every crew member reads as a site worker in work clothes. The original
   lighting survives as a per-pixel shade value, so the chibi volume, folds
   and outlines are kept while the materials change.

2. Gear layers drawn on top at runtime only when the item is equipped:
   hard hat, hi-vis vest, safety glasses, and a backpack (straps in front,
   pack body behind or over the back depending on facing).

Every layer pixel stores a material slot in R (slot * 16), a shade in G and
alpha in A. Slots: 1 hide (clear what is under it), 2 main, 3 trim/reflective,
4 dark (straps, zip, frame), 5 lens (translucent), 6 metal, 7 outline.
"""
from __future__ import annotations

from collections import deque

import numpy as np


# Small numpy stand-ins for scipy.ndimage (CI installs only numpy + pillow).
def _dilate(mask, iterations=1):
    out = mask.copy()
    for _ in range(iterations):
        grown = out.copy()
        grown[1:] |= out[:-1]
        grown[:-1] |= out[1:]
        grown[:, 1:] |= out[:, :-1]
        grown[:, :-1] |= out[:, 1:]
        out = grown
    return out


def _erode(mask, iterations=1):
    return ~_dilate(~mask, iterations)


def _label(mask):
    lab = np.zeros(mask.shape, np.int32)
    h, w = mask.shape
    n = 0
    for y, x in zip(*np.nonzero(mask)):
        if lab[y, x]:
            continue
        n += 1
        lab[y, x] = n
        q = deque([(y, x)])
        while q:
            cy, cx = q.popleft()
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ny, nx = cy + dy, cx + dx
                if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not lab[ny, nx]:
                    lab[ny, nx] = n
                    q.append((ny, nx))
    return lab, n


def _fill_holes(mask):
    lab, n = _label(~mask)
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    holes = (lab > 0) & ~np.isin(lab, list(border))
    return mask | holes


class ndimage:  # noqa: N801 - mirrors the scipy names used below
    label = staticmethod(_label)
    binary_dilation = staticmethod(lambda m, iterations=1: _dilate(m, iterations))
    binary_fill_holes = staticmethod(_fill_holes)
    binary_closing = staticmethod(lambda m, iterations=1: _erode(_dilate(m, iterations), iterations))

# ---------------------------------------------------------------- body classes
B_REMOVED, B_BASE, B_SKIN, B_HAIR, B_SHIRT, B_PANTS, B_EYE, B_OUTLINE = range(8)
B_HANDS, B_BOOT, B_TOE, B_SOLE, B_EAR, B_KNEE = 8, 9, 10, 11, 12, 13
BODY_CLASS_NAMES = {
    B_REMOVED: "REMOVED", B_BASE: "BASE", B_SKIN: "SKIN", B_HAIR: "HAIR", B_SHIRT: "SHIRT",
    B_PANTS: "PANTS", B_EYE: "EYE", B_OUTLINE: "OUTLINE", B_HANDS: "HANDS", B_BOOT: "BOOT",
    B_TOE: "TOE", B_SOLE: "SOLE", B_EAR: "EAR", B_KNEE: "KNEE",
}

# ---------------------------------------------------------------- gear layers
S_NONE, S_HIDE, S_MAIN, S_TRIM, S_DARK, S_LENS, S_METAL, S_OUTLINE = range(8)
LAYERS = ["pack_back", "vest", "pack_front", "helmet", "glasses", "scouter"]
LENS_ALPHA = 120

WAIST = 0.685


def _comps(mask, min_size=20):
    lab, n = ndimage.label(mask)
    out = []
    for i in range(1, n + 1):
        m = lab == i
        if m.sum() >= min_size:
            ys, xs = np.nonzero(m)
            out.append((m, ys.min(), ys.max(), xs.min(), xs.max()))
    return out


def geometry(gen, facing: str, cell: np.ndarray) -> dict:
    """Per-frame anatomy, measured on the original (style 0) frame."""
    cls, _shade, parts = gen.classify(cell)
    H, W = cls.shape
    cx, ear_y, rx, face_side = gen.head_geometry(facing, parts, (H, W))
    skin_y, skin_x = np.nonzero(parts["skin"])
    if facing == "up" or len(skin_y) == 0:
        forehead = ear_y - rx * 0.62
        neck = H * 0.47
    else:
        forehead = float(skin_y.min())
        neck = float(skin_y.max())
    # Torso: the largest armour mass crossing the chest rows.
    best = None
    for m, y0, y1, x0, x1 in _comps(cls == gen.C_ARMOR, 60):
        if y0 <= H * 0.64 and y1 >= H * 0.55:
            size = m.sum()
            if best is None or size > best[0]:
                best = (size, x0, x1)
    tx0, tx1 = (best[1], best[2]) if best else (int(W * 0.30), int(W * 0.70))
    # Boots: the accent masses that reach the ground.
    boots = [c for c in _comps(cls == gen.C_ACCENT, 60) if c[2] >= H * 0.92]
    boot_top = min((c[1] for c in boots), default=int(H * 0.85))
    knees = [c for c in _comps(cls == gen.C_ACCENT, 40) if H * 0.74 <= (c[1] + c[2]) / 2 <= H * 0.88 and c[2] < H * 0.92]
    eye_y, eye_x = np.nonzero(parts["scouter"])
    eye = (eye_y.min(), eye_y.max(), eye_x.min(), eye_x.max()) if len(eye_y) else None
    return dict(H=H, W=W, cx=cx, ear_y=ear_y, rx=rx, face=face_side, forehead=forehead, neck=neck,
                tx0=int(tx0), tx1=int(tx1), boot_top=int(boot_top), boots=boots, knees=knees,
                eye=eye, parts=parts, base_cls=cls)


def body_classes(gen, facing: str, cell: np.ndarray, cls: np.ndarray, shade: np.ndarray, geo: dict):
    """Turn a (restyled) suit class map into the workwear body classes."""
    H, W = cls.shape
    _h, s_, v_ = gen.hsv(cell)
    yy, xx = np.mgrid[0:H, 0:W]
    out = np.zeros((H, W), np.uint8)
    sh = shade.copy()
    present = cls != gen.C_REMOVED
    out[present] = B_BASE
    out[cls == gen.C_OUTLINE] = B_OUTLINE

    head = yy < geo["neck"] + 1
    out[head & (cls == gen.C_SKIN)] = B_SKIN
    out[cls == gen.C_HAIR] = B_HAIR
    lens = (cls == gen.C_SCOUTER) | (head & (cls == gen.C_BASE) & (_h >= 0.20) & (_h <= 0.50) & (s_ >= 0.25) & (v_ >= 0.12))
    out[lens] = B_EYE
    sh[lens] = np.clip(v_[lens], 0, 1)
    if facing == "down" and lens.any():
        # The scouter came off: mirror the real eye across the face so both
        # eyes match. Only classes and shades change; the approved sheet
        # binary stays untouched.
        ly, lx = np.nonzero(lens)
        rows = geo["parts"]["skin"][ly.min():ly.max() + 1]
        sx = np.nonzero(rows.any(0))[0]
        fc = (sx.min() + sx.max()) / 2.0 if len(sx) else W / 2.0
        zone = ndimage.binary_dilation(lens, iterations=2) & head & (cls != gen.C_HAIR)
        zy, zx = np.nonzero(zone)
        mx = np.clip(np.round(2 * fc - zx).astype(int), 0, W - 1)
        src_cls = cls[zy, mx]
        src_v = v_[zy, mx]
        is_skin = src_cls == gen.C_SKIN
        out[zy[is_skin], zx[is_skin]] = B_SKIN
        sh[zy[is_skin], zx[is_skin]] = shade[zy, mx][is_skin]
        is_ink = (src_cls == gen.C_BASE) & (src_v < 0.10) | (src_cls == gen.C_OUTLINE)
        out[zy[is_ink], zx[is_ink]] = B_OUTLINE
        is_eye = (src_cls == gen.C_BASE) & (src_v >= 0.10)
        out[zy[is_eye], zx[is_eye]] = B_EYE
        sh[zy[is_eye], zx[is_eye]] = src_v[is_eye]
    # Ear cups: the old headphone shells plus their inner frame lines.
    # The white-detector also catches eye whites; keep only cup-sized shells.
    shells = _comps(geo["parts"]["headphones"], 20)
    biggest = max((m.sum() for m, *_ in shells), default=0)
    phones = np.zeros_like(geo["parts"]["headphones"])
    for m, *_ in shells:
        if m.sum() >= biggest * 0.6:
            phones |= m
    cups = ndimage.binary_fill_holes(ndimage.binary_closing(phones, iterations=2))
    ear = cups & np.isin(cls, [gen.C_BASE, gen.C_ARMOR]) & (v_ >= 0.10)
    out[ear] = B_EAR
    sh[ear] = np.clip((v_[ear] - 0.30) / 0.65, 0, 1) * 0.6 + 0.3

    # Below the neck everything that is not ink is cloth, glove or boot.
    ink = (v_ < 0.10) & (cls == gen.C_BASE)
    cloth = present & ~head & ~ink & np.isin(cls, [gen.C_BASE, gen.C_ARMOR, gen.C_ACCENT, gen.C_SKIN])
    collar = present & head & np.isin(cls, [gen.C_ARMOR, gen.C_ACCENT])
    base_shade = np.clip((v_ - 0.08) / 0.80, 0, 1)
    armor_shade = np.clip((v_ - 0.50) / 0.50, 0, 1) * 0.55 + 0.45
    accent_shade = np.clip((v_ - 0.45) / 0.55, 0, 1) * 0.55 + 0.40
    cloth_shade = np.where(cls == gen.C_ARMOR, armor_shade, np.where(cls == gen.C_ACCENT, accent_shade, base_shade * 0.75))
    out[collar] = B_SHIRT
    sh[collar] = cloth_shade[collar]

    upper = cloth & (yy < H * WAIST)
    lower = cloth & (yy >= H * WAIST) & (yy < geo["boot_top"])
    out[upper] = B_SHIRT
    out[lower] = B_PANTS
    sh[upper | lower] = cloth_shade[upper | lower]

    for m, *_ in geo["knees"]:
        k = m & lower
        out[k] = B_KNEE
        sh[k] = np.clip((v_[k] - 0.45) / 0.55, 0, 1)

    # Hands: dark compact masses at the end of each arm (v < 0.30).
    seeds = cloth & (cls == gen.C_BASE) & (v_ < 0.30) & (yy >= H * 0.645) & (yy < geo["boot_top"])
    hands = np.zeros_like(seeds)
    for m, y0, y1, x0, x1 in _comps(seeds, 40):
        if y1 >= H * 0.70 and (y1 - y0) < H * 0.22:
            hands |= m
    hands = ndimage.binary_dilation(hands, iterations=2) & cloth & (yy >= H * 0.64) & (v_ < 0.55) & (yy < geo["boot_top"])
    out[hands] = B_HANDS
    sh[hands] = np.clip((v_[hands] - 0.06) / 0.40, 0, 1)

    # Boots, toe caps and soles.
    boot = present & ~ink & (yy >= geo["boot_top"])
    boot_shade = np.clip((v_ - 0.10) / 0.85, 0, 1)
    out[boot] = B_BOOT
    sh[boot] = boot_shade[boot]
    sole = np.zeros_like(boot)
    toe = np.zeros_like(boot)
    for m, y0, y1, x0, x1 in _comps(boot, 60):
        cols = np.nonzero(m.any(0))[0]
        for x in cols:
            ys = np.nonzero(m[:, x])[0]
            sole[max(ys.max() - 3, ys.min()):ys.max() + 1, x] = True
        h = y1 - y0 + 1
        w = x1 - x0 + 1
        lowish = yy >= y0 + h * 0.48
        if facing == "down":
            toe |= m & lowish & (np.abs(xx - (x0 + x1) / 2) <= w * 0.42)
        elif facing in ("left", "right"):
            front = (xx >= x0 + w * 0.62) if facing == "right" else (xx <= x1 - w * 0.62)
            toe |= m & lowish & front
    sole &= boot
    toe &= boot & ~sole
    out[toe] = B_TOE
    out[sole] = B_SOLE
    sh[sole] = np.clip(sh[sole] * 0.6, 0, 1)
    return out, sh


# ------------------------------------------------------------------- drawing
class Layer:
    def __init__(self, H, W):
        self.slot = np.zeros((H, W), np.uint8)
        self.shade = np.zeros((H, W), np.float32)
        self.alpha = np.zeros((H, W), np.uint8)

    def paint(self, mask, slot, shade, alpha=255):
        self.slot[mask] = slot
        self.shade[mask] = shade[mask] if isinstance(shade, np.ndarray) else shade
        self.alpha[mask] = alpha

    def outline(self, width=2, only_slots=(S_MAIN, S_TRIM, S_DARK, S_METAL), keep_inside=None):
        solid = np.isin(self.slot, only_slots)
        ring = ndimage.binary_dilation(solid, iterations=width) & ~solid & (self.slot != S_HIDE)
        if keep_inside is not None:
            ring &= keep_inside
        self.slot[ring] = S_OUTLINE
        self.alpha[ring] = 255
        self.shade[ring] = 0

    def encode(self):
        out = np.zeros(self.slot.shape + (4,), np.uint8)
        out[..., 0] = self.slot * 16
        out[..., 1] = (np.clip(self.shade, 0, 1) * 255).astype(np.uint8)
        out[..., 3] = self.alpha
        return out


def _ellipse(yy, xx, cy, cx, ry, rx):
    return ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0


def _lit(yy, xx, cy, cx, ry, rx):
    """Top-left lit dome shade, 0..1."""
    nx = np.clip((xx - cx) / rx, -1, 1)
    ny = np.clip((yy - cy) / ry, -1, 1)
    return np.clip(0.62 - 0.35 * nx - 0.45 * ny, 0.12, 1.0)


def helmet_layer(facing, geo):
    H, W = geo["H"], geo["W"]
    L = Layer(H, W)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    cx, rx, face = geo["cx"], geo["rx"], geo["face"]
    brim = geo["forehead"] + (H * 0.030 if facing != "up" else 0)
    # Clear the hair/scalp above the brim line so the hat replaces it.
    above = yy < brim
    if facing in ("left", "right"):
        trailing = (yy < geo["ear_y"] + rx * 0.55) & ((-face) * (xx - cx) > rx + 7)
        above |= trailing
    L.paint(above, S_HIDE, 0.0, 0)
    dcx = cx - face * 2.0
    rx_d = rx + 5.0
    ry_d = rx * 0.92
    dome = _ellipse(yy, xx, brim, dcx, ry_d, rx_d) & (yy <= brim)
    L.paint(dome, S_MAIN, _lit(yy, xx, brim - ry_d * 0.55, dcx, ry_d, rx_d))
    # Centre ridge (front/back) or a crown rib (side).
    if facing in ("down", "up"):
        rib = dome & (np.abs(xx - dcx) <= 3.0) & (yy < brim - 3)
        L.paint(rib, S_TRIM, 0.75 - (yy - (brim - ry_d)) / (ry_d * 2.4))
        rib_edge = dome & (np.abs(np.abs(xx - dcx) - 4.0) < 0.6) & (yy < brim - 3)
        L.paint(rib_edge, S_MAIN, 0.30)
    else:
        rib = dome & (np.abs(yy - (brim - ry_d * 0.55)) <= 1.5)
        L.paint(rib, S_TRIM, 0.70)
    # Brim: wider than the dome; a forward peak in side views.
    bh = 5.0
    if facing in ("down", "up"):
        bx0, bx1 = dcx - rx_d - 5, dcx + rx_d + 5
    else:
        back = -face
        ends = sorted([dcx + back * (rx_d + 3), dcx + face * (rx_d + 15)])
        bx0, bx1 = ends
    brim_band = (yy >= brim - 1) & (yy <= brim + bh) & (xx >= bx0) & (xx <= bx1)
    # Rounded brim ends.
    brim_band &= ~(((xx < bx0 + 3) | (xx > bx1 - 3)) & (yy > brim + bh - 2))
    L.paint(brim_band, S_MAIN, np.where(yy < brim + 1.5, 0.82, 0.38))
    under = (yy > brim + bh - 1.5) & (yy <= brim + bh) & (xx >= bx0 + 1) & (xx <= bx1 - 1)
    L.paint(under, S_MAIN, 0.22)
    # Front sticker (company badge) on the front view only.
    if facing == "down":
        badge = (np.abs(xx - (dcx + rx_d * 0.42)) <= 4) & (np.abs(yy - (brim - ry_d * 0.32)) <= 3)
        L.paint(badge & dome, S_METAL, 0.9)
    L.outline(2)
    return L


def glasses_layer(facing, geo):
    H, W = geo["H"], geo["W"]
    L = Layer(H, W)
    if facing == "up" or geo["eye"] is None:
        return L
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    ey0, ey1, ex0, ex1 = geo["eye"]
    skin = geo["parts"]["skin"]
    top = ey0 + 2
    bottom = ey1 - 1
    if facing == "down":
        rows = skin[int(top):int(bottom) + 1]
        cols = np.nonzero(rows.any(0))[0]
        fx0, fx1 = (cols.min() + 3, cols.max() - 3) if len(cols) else (ex0 - 30, ex1)
        lens = (yy >= top) & (yy <= bottom) & (xx >= fx0) & (xx <= fx1)
        mid = (fx0 + fx1) / 2
        bridge = lens & (np.abs(xx - mid) <= 2) & (yy > top + 3)
        lens &= ~bridge
        L.paint(lens, S_LENS, 0.55 + 0.35 * ((xx - fx0) / max(1, fx1 - fx0) < 0.25), LENS_ALPHA)
        glint = lens & (np.abs((xx - fx0) - (yy - top) * 1.2 - 6) < 1.2)
        L.paint(glint, S_LENS, 1.0, 190)
        frame_top = (yy >= top - 1) & (yy <= top + 1) & (xx >= fx0 - 1) & (xx <= fx1 + 1)
        L.paint(frame_top, S_DARK, 0.35)
        L.paint(bridge & (yy <= top + 6), S_DARK, 0.35)
        sides = (yy >= top) & (yy <= bottom) & ((np.abs(xx - fx0) <= 1) | (np.abs(xx - fx1) <= 1))
        L.paint(sides, S_DARK, 0.3)
    else:
        face = geo["face"]
        lx0, lx1 = ex0 - 1, ex1 + 2
        lens = (yy >= top) & (yy <= bottom) & (xx >= lx0) & (xx <= lx1)
        L.paint(lens, S_LENS, 0.7, LENS_ALPHA)
        L.paint(lens & (np.abs((xx - lx0) - (yy - top) - 3) < 1.2), S_LENS, 1.0, 190)
        L.paint((yy >= top - 1) & (yy <= top + 1) & (xx >= lx0 - 1) & (xx <= lx1 + 1), S_DARK, 0.35)
        # Temple arm back to the ear cup.
        ear_x = geo["cx"] - face * geo["rx"] * 0.35
        t0, t1 = sorted([ear_x, lx0 if face > 0 else lx1])
        L.paint((yy >= top) & (yy <= top + 1) & (xx >= t0) & (xx <= t1), S_DARK, 0.3)
        L.paint((yy >= top) & (yy <= bottom) & (np.abs(xx - (lx1 if face > 0 else lx0)) <= 1), S_DARK, 0.3)
    return L


def vest_layer(facing, geo, body):
    H, W = geo["H"], geo["W"]
    L = Layer(H, W)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    tx0, tx1 = geo["tx0"], geo["tx1"]
    tcx = (tx0 + tx1) / 2
    solid = np.isin(body, [B_SHIRT, B_BASE]) & (yy >= geo["neck"] - 1)
    top = H * 0.485
    hem = H * 0.700
    torso = solid & (yy >= top) & (yy <= hem) & (xx >= tx0 - 2) & (xx <= tx1 + 2)
    # Over the shoulders: the upper part of each shoulder mass.
    shoulder = solid & (yy >= geo["neck"] - 1) & (yy < H * 0.535) & (xx >= tx0 - 16) & (xx <= tx1 + 16)
    vest = torso | shoulder
    shade = np.clip(0.80 - 0.40 * (xx - tx0) / max(1, tx1 - tx0) - 0.15 * (yy - top) / (hem - top), 0.25, 1.0)
    L.paint(vest, S_MAIN, shade)
    # Two horizontal reflective bands + suspender bands (ANSI class 2 style).
    for band in (0.585, 0.645):
        b = vest & (yy >= H * band) & (yy <= H * band + 4)
        L.paint(b, S_TRIM, 0.85)
    if facing in ("down", "up"):
        for sx in (tx0 + 9, tx1 - 12):
            s = vest & (xx >= sx) & (xx <= sx + 3) & (yy <= H * 0.585)
            L.paint(s, S_TRIM, 0.85)
    if facing == "down":
        zip_ = vest & (np.abs(xx - tcx) <= 1) & (yy >= top + 4)
        L.paint(zip_, S_DARK, 0.4)
    L.outline(1, keep_inside=~solid | (yy < top) | (yy > hem))
    return L


def pack_layers(facing, geo, body):
    H, W = geo["H"], geo["W"]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    back = Layer(H, W)
    front = Layer(H, W)
    tx0, tx1 = geo["tx0"], geo["tx1"]
    tcx = (tx0 + tx1) / 2
    top, bot = H * 0.475, H * 0.715
    if facing == "up":
        half = (tx1 - tx0) * 0.40
        pack = (np.abs(xx - tcx) <= half) & (yy >= top + 2) & (yy <= bot)
        corner = ((np.abs(xx - tcx) > half - 4) & ((yy < top + 6) | (yy > bot - 4)))
        pack &= ~corner
        front.paint(pack, S_MAIN, np.clip(0.78 - 0.45 * (xx - (tcx - half)) / (2 * half) - 0.12 * (yy - top) / (bot - top), 0.2, 1))
        pocket = (np.abs(xx - tcx) <= half - 6) & (yy >= top + (bot - top) * 0.55) & (yy <= bot - 4)
        front.paint(pocket, S_MAIN, 0.42)
        front.paint(pocket & (np.abs(yy - (top + (bot - top) * 0.55)) <= 1), S_DARK, 0.3)
        front.paint((np.abs(xx - tcx) <= half - 3) & (np.abs(yy - (top + 9)) <= 1), S_DARK, 0.3)
        tab = (np.abs(xx - tcx) <= 5) & (yy >= top + (bot - top) * 0.70) & (yy <= top + (bot - top) * 0.70 + 3)
        front.paint(tab, S_TRIM, 0.9)
        for sx in (tcx - half + 3, tcx + half - 6):
            front.paint((xx >= sx) & (xx <= sx + 2) & (yy >= top + 12) & (yy <= bot - 2), S_DARK, 0.35)
        handle = (np.abs(xx - tcx) <= 7) & (yy >= top - 3) & (yy <= top + 1) & ~(np.abs(xx - tcx) <= 4) | \
                 (np.abs(xx - tcx) <= 7) & (np.abs(yy - (top - 3)) <= 1)
        front.paint(handle, S_DARK, 0.4)
        front.outline(2)
    elif facing == "down":
        # Pack body sits behind; only its top shows beside the neck.
        pack = (xx >= tx0 + 2) & (xx <= tx1 - 2) & (yy >= top - 4) & (yy <= bot)
        back.paint(pack, S_MAIN, 0.45)
        back.outline(2)
        for sx in (tx0 + 5, tx1 - 9):
            strap = (xx >= sx) & (xx <= sx + 4) & (yy >= geo["neck"] - 1) & (yy <= H * 0.665)
            strap &= np.isin(body, [B_SHIRT, B_BASE])
            front.paint(strap, S_DARK, np.where(xx < sx + 1.5, 0.6, 0.35))
            buckle = strap & (np.abs(yy - H * 0.615) <= 2)
            front.paint(buckle, S_METAL, 0.85)
        chest = (xx >= tx0 + 7) & (xx <= tx1 - 7) & (np.abs(yy - H * 0.560) <= 1)
        front.paint(chest & np.isin(body, [B_SHIRT, B_BASE]), S_DARK, 0.4)
    else:
        face = geo["face"]
        edge = tx0 if face > 0 else tx1
        depth = 30.0
        top = geo["neck"] - 4
        x0, x1 = sorted([edge - face * depth, edge + face * 6])
        pack = (xx >= x0) & (xx <= x1) & (yy >= top) & (yy <= bot)
        round_ = ((np.abs(xx - (edge - face * depth)) < 3) & ((yy < top + 5) | (yy > bot - 4)))
        pack &= ~round_
        back.paint(pack, S_MAIN, np.clip(0.75 - 0.30 * (yy - top) / (bot - top) - 0.15 * (np.abs(xx - edge) / depth), 0.2, 1))
        roll = pack & (yy <= top + 6)
        back.paint(roll, S_MAIN, 0.88)
        back.paint(pack & (np.abs(yy - (top + 7)) <= 1), S_DARK, 0.3)
        pocket = (xx >= x0 + (2 if face > 0 else 0)) & (xx <= x1 - (0 if face > 0 else 2)) & (yy >= top + (bot - top) * 0.55)
        outer = np.abs(xx - (edge - face * depth)) <= 9
        back.paint(pack & pocket & outer, S_MAIN, 0.40)
        back.paint(pack & (np.abs(yy - (top + (bot - top) * 0.55)) <= 1) & outer, S_DARK, 0.3)
        back.paint(pack & outer & (np.abs(yy - (top + (bot - top) * 0.72)) <= 1) & (np.abs(xx - (edge - face * (depth - 4))) <= 2), S_TRIM, 0.9)
        back.outline(2)
        sx = (tx0 + tx1) / 2 - face * 2
        strap = (np.abs(xx - sx) <= 2) & (yy >= geo["neck"] - 1) & (yy <= H * 0.64) & np.isin(body, [B_SHIRT, B_BASE])
        front.paint(strap, S_DARK, 0.35)
        front.paint(strap & (np.abs(yy - H * 0.60) <= 2), S_METAL, 0.85)
    return back, front


def scouter_layer(facing, geo, cell):
    """The original monocular lens, now an optional item drawn on top."""
    H, W = geo["H"], geo["W"]
    L = Layer(H, W)
    h_, s_, v_ = _hsv_tuple(cell)
    head = np.arange(H)[:, None] < geo["neck"] + 1
    lens = (geo["base_cls"] == 6) | (head & (h_ >= 0.20) & (h_ <= 0.50) & (s_ >= 0.25) & (v_ >= 0.12) & (cell[..., 3] > 140))
    if not lens.any():
        return L
    L.paint(lens, S_MAIN, np.clip((v_ - 0.20) / 0.80, 0, 1))
    L.outline(1)
    return L


def _hsv_tuple(cell):
    c = cell[..., :3].astype(np.float32) / 255.0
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


def gear_layers(facing, geo, body, cell=None):
    back, front = pack_layers(facing, geo, body)
    return {
        "pack_back": back,
        "vest": vest_layer(facing, geo, body),
        "pack_front": front,
        "helmet": helmet_layer(facing, geo),
        "glasses": glasses_layer(facing, geo),
        "scouter": scouter_layer(facing, geo, cell) if cell is not None else Layer(geo["H"], geo["W"]),
    }
