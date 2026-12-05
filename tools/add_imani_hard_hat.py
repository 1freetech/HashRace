"""Give Imani Vale a white site-supervisor hard hat (v0.190).

Imani's authored 3x4 sheet already has safety glasses and a vest; this adds a
hard hat in the sheet's own chunky 4 px pixel scale. The original packed sheet
is kept as art/sprites/source/imani_vale_12frame_base.png so the result is
reproducible:

    python3 tools/add_imani_hard_hat.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
BASE = ROOT / "Godot/art/sprites/source/imani_vale_12frame_base.png"
OUT = ROOT / "Godot/art/sprites/imani_vale_12frame.png"
CELL = (160, 240)
BLOCK = 4
INK = (21, 26, 32, 255)
HAT = [(125, 135, 145), (180, 188, 197), (217, 222, 227), (242, 244, 245), (255, 255, 255)]


def hsv(c):
    c = c[..., :3].astype(np.float32) / 255.0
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
    return h / 6.0, np.where(mx > 0, d / np.maximum(mx, 1e-6), 0), mx


def glasses_box(cell):
    h, s, v = hsv(cell)
    a = cell[..., 3] > 80
    yy = np.arange(cell.shape[0])[:, None]
    g = a & (h > 0.09) & (h < 0.18) & (s > 0.6) & (v > 0.75) & (yy < 112)
    ys, xs = np.nonzero(g)
    if len(ys) < 12:
        return None
    return ys.min(), ys.max(), xs.min(), xs.max()


def hat_geometry(cell, facing, front_geo):
    a = cell[..., 3] > 80
    if facing in ("down", "up"):
        brim = front_geo["brim"]
        cols = np.nonzero(a[brim - 6])[0]
        cx = (cols.min() + cols.max()) / 2.0
        half = (cols.max() - cols.min()) / 2.0 + 2
        return {"brim": brim, "x0": cx - half, "x1": cx + half, "peak": 0, "face": 0}
    box = glasses_box(cell)
    top, _bot, gx0, gx1 = box
    brim = int(top) - 6
    if facing == "left":
        face_x = gx0
        return {"brim": brim, "x0": face_x - 2, "x1": face_x + 66, "peak": -14, "face": -1}
    face_x = gx1
    return {"brim": brim, "x0": face_x - 66, "x1": face_x + 2, "peak": 14, "face": 1}


def draw_hat(cell, geo):
    H, W = cell.shape[:2]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    brim, x0, x1 = geo["brim"], geo["x0"], geo["x1"]
    cx = (x0 + x1) / 2.0
    rx = (x1 - x0) / 2.0 * 0.86
    ry = rx * 0.92
    dome = (((xx - cx) / rx) ** 2 + ((yy - brim) / ry) ** 2 <= 1.0) & (yy <= brim)
    peak = geo["peak"]
    bx0, bx1 = (cx - rx - 4 + min(peak, 0), cx + rx + 4 + max(peak, 0))
    brim_band = (yy > brim - 2) & (yy <= brim + 6) & (xx >= bx0) & (xx <= bx1)
    hat = dome | brim_band
    # Snap to the sheet's chunky 4 px pixels.
    q = np.zeros_like(hat)
    for by in range(0, H, BLOCK):
        for bx in range(0, W, BLOCK):
            if hat[by:by + BLOCK, bx:bx + BLOCK].mean() >= 0.5:
                q[by:by + BLOCK, bx:bx + BLOCK] = True
    hat = q
    # Everything of the hair/bun above the brim is replaced by the hat.
    hide = (yy < brim) & ~hat
    cell[hide] = 0
    # Shade: top-left light, darker brim underside, centre ridge.
    nx = np.clip((xx - cx) / rx, -1, 1)
    ny = np.clip((yy - (brim - ry)) / max(ry, 1), 0, 1)
    shade = np.clip(0.78 - 0.32 * nx - 0.35 * ny, 0, 0.99)
    shade[brim_band & hat] = 0.45
    shade[(yy > brim + 3) & hat] = 0.18
    if geo["face"] == 0:
        ridge = hat & (np.abs(xx - cx) < BLOCK) & (yy < brim - BLOCK)
        shade[ridge] = 0.95
    else:
        rib = hat & (np.abs(yy - (brim - ry * 0.5)) < BLOCK / 2)
        shade[rib] = 0.95
    idx = np.clip((shade * len(HAT)).astype(int), 0, len(HAT) - 1)
    for i, col in enumerate(HAT):
        m = hat & (idx == i)
        cell[m] = (*col, 255)
    # 4 px ink outline around the silhouette, like the rest of the art.
    grown = hat.copy()
    for _ in range(BLOCK):
        g = grown.copy()
        g[1:] |= grown[:-1]
        g[:-1] |= grown[1:]
        g[:, 1:] |= grown[:, :-1]
        g[:, :-1] |= grown[:, 1:]
        grown = g
    ring = grown & ~hat & (cell[..., 3] < 200)
    cell[ring] = INK
    return cell


def main():
    sheet = np.array(Image.open(BASE).convert("RGBA"))
    out = sheet.copy()
    facings = ["down", "left", "right", "up"]
    front = {}
    for col in range(3):
        box = glasses_box(sheet[0:CELL[1], col * CELL[0]:(col + 1) * CELL[0]])
        front[col] = {"brim": int(box[0]) - 10}
    for row, facing in enumerate(facings):
        for col in range(3):
            y0, x0 = row * CELL[1], col * CELL[0]
            cell = out[y0:y0 + CELL[1], x0:x0 + CELL[0]].copy()
            geo = hat_geometry(cell, facing, front[col])
            out[y0:y0 + CELL[1], x0:x0 + CELL[0]] = draw_hat(cell, geo)
    Image.fromarray(out, "RGBA").save(OUT, optimize=True)
    print("wrote", OUT.relative_to(ROOT))


if __name__ == "__main__":
    main()
